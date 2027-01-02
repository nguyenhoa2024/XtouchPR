/* ssl.core, ssl.context, ssl.x509 and ssl.config of LuaSec 1.3.2 on mbedTLS 3.6 (TLS 1.2 and 1.3). Same names, arguments, results and error words as LuaSec's OpenSSL modules, written for this app.
   TLS 1.0 and 1.1, and curves mbedTLS lacks, by OpenSSL 1.1.1 (Lua/oldtls.h) when it is in the program: at once when the script asks for them; for "any" only after the other side has said that it has nothing
   newer. A client then needs a second connection, because a handshake cannot start again: renew() puts it on the same descriptor, and only while no other data has gone over the first one. Certificates are always read and judged
   by mbedTLS, with the same settings.
   Differences: no DANE or compression (asking for one is an error), no pre-shared keys below TLS 1.2; an ALPN function on the server is called once with an empty list. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/socket.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <arpa/inet.h>
#include <unistd.h>
#include "lua.h"
#include "lauxlib.h"
#include "mocpath.h"
#include "oldtls.h"
#include "tlsflight.h"
#include "../luasocket/src/buffer.h"
#include "../luasocket/src/io.h"
#include "../luasocket/src/timeout.h"
#include "../luasocket/src/socket.h"
#include "../luasocket/src/moc_luasocket.h"
#include "mbedtls/ssl.h"
#include "mbedtls/entropy.h"
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/error.h"
#include "mbedtls/oid.h"
#include "mbedtls/pem.h"
#include "mbedtls/pk.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"
#include <stddef.h>
#ifndef SOCKET_SELECT                                                /* the condition of usocket.c, where these are private: another flag for "writable" means waiting for ever once the send buffer is full */
#include <poll.h>
#define WAITFD_R POLLIN
#define WAITFD_W POLLOUT
#else
#define WAITFD_R 1
#define WAITFD_W 2
#endif

#define CTX_MT "SSL:Context"
#define CONN_MT "SSL:Connection"
#define CERT_MT "SSL:Certificate"
#define CTX_CHECK(L) ((Ctx *)luaL_checkudata(L, 1, CTX_MT))
#define CONN_CHECK(L) ((Conn *)luaL_checkudata(L, 1, CONN_MT))
enum { MODE_INVALID, MODE_SERVER, MODE_CLIENT };
enum { NEW, CONNECTED, CLOSED };
enum { VERIFY_PEER = 1, VERIFY_FAIL_IF_NO_CERT = 2 };
enum { EXT_CONTINUE = 1, EXT_IGNORE_PURPOSE = 2 };
#define OLD_FAIL (-0x7F01)                                           /* in Conn.err: moc_otls_why, kept in Conn.why */
enum { FIRST, NEWER, DIALING, OLDER };                               /* Conn.way: nothing sent yet, mbedTLS, a new connection for OpenSSL, OpenSSL */
#define SSL_FAIL (-100)                                              /* an I/O result: the reason is in Conn.err */

typedef struct { mbedtls_x509_crt crt; mbedtls_pk_context key; int has_crt, has_key; } Pair;
typedef struct {
    mbedtls_ssl_config conf; mbedtls_entropy_context entropy; mbedtls_ctr_drbg_context rng; mbedtls_x509_crt ca;
    Pair *pairs[8]; int npairs, mode, verify, ext, has_ca, min, max, ready;
    int suites[128]; int has_suites; uint16_t groups[16]; int has_groups; char *alpn[17], *alpn_text; lua_State *L; int depth;
    int versions, direct; char *ciphers13, *ciphers, *curves;      /* for OpenSSL: MOC_TLS* that are allowed; direct: mbedTLS cannot do what was asked for */
} Ctx;
typedef struct { t_socket sock; t_io io; t_buffer buf; t_timeout tm; mbedtls_ssl_context ssl; Ctx *ctx; int state, alive, err, os, sni_strict; char *sni; uint32_t flags[10]; int nflags; unsigned char own[10];      /* own: that certificate signed itself */
    char *host; unsigned host_rules;                                 /* sethost, sethostflags */
    moc_otls *old; moc_otls_first first; int way, fresh, refused; char *name, why[256]; uint32_t verdict; mbedtls_x509_crt peer;
    moc_flight flight; } Conn;
typedef struct { mbedtls_x509_crt crt; int utf8; } Cert;

static const char *err_text(int e, char *b, size_t n) {
    if (e == MBEDTLS_ERR_X509_CERT_VERIFY_FAILED || e == MBEDTLS_ERR_SSL_CA_CHAIN_REQUIRED) return "certificate verify failed";
    if (e == MBEDTLS_ERR_SSL_INVALID_RECORD) return "wrong version number";                               /* the other side does not speak TLS */
    if (e == MBEDTLS_ERR_SSL_FATAL_ALERT_MESSAGE) return "tlsv1 alert";
    if (e == MBEDTLS_ERR_SSL_CONN_EOF) return "unexpected eof while reading";
    mbedtls_strerror(e, b, n); return b;
}
/* The reasons OpenSSL gives for the alerts of the other side: LuaSec passes them on, and scripts compare them. */
static const char *alert_text(int n) {
    static const struct { unsigned char n; const char *text; } A[] = { {10, "sslv3 alert unexpected message"}, {20, "sslv3 alert bad record mac"}, {21, "tlsv1 alert decryption failed"}, {22, "tlsv1 alert record overflow"},
        {30, "sslv3 alert decompression failure"}, {40, "sslv3 alert handshake failure"}, {41, "sslv3 alert no certificate"}, {42, "sslv3 alert bad certificate"}, {43, "sslv3 alert unsupported certificate"},
        {44, "sslv3 alert certificate revoked"}, {45, "sslv3 alert certificate expired"}, {46, "sslv3 alert certificate unknown"}, {47, "sslv3 alert illegal parameter"}, {48, "tlsv1 alert unknown ca"},
        {49, "tlsv1 alert access denied"}, {50, "tlsv1 alert decode error"}, {51, "tlsv1 alert decrypt error"}, {60, "tlsv1 alert export restriction"}, {70, "tlsv1 alert protocol version"}, {71, "tlsv1 alert insufficient security"},
        {80, "tlsv1 alert internal error"}, {86, "tlsv1 alert inappropriate fallback"}, {90, "tlsv1 alert user cancelled"}, {100, "tlsv1 alert no renegotiation"}, {109, "tlsv13 alert missing extension"}, {110, "tlsv1 unsupported extension"},
        {111, "tlsv1 certificate unobtainable"}, {112, "tlsv1 unrecognized name"}, {113, "tlsv1 bad certificate status response"}, {114, "tlsv1 bad certificate hash value"}, {116, "tlsv13 alert certificate required"} };
    for (size_t i = 0; i < sizeof A / sizeof *A; i++) if (A[i].n == n) return A[i].text;
    return "tlsv1 alert";
}
/* Asked of the original on 28 Dec 2026 (OpenSSL's words); the rest is err_text. */
static const char *conn_text(Conn *c, char *b, size_t n) {
    int e = c->err, server = c->ctx->mode == MODE_SERVER; const unsigned char *f = c->first.b, *m = c->ssl.MBEDTLS_PRIVATE(in_msg);
    if (e == MBEDTLS_ERR_SSL_FATAL_ALERT_MESSAGE) return alert_text(m ? m[1] : 0);
    if (e == MBEDTLS_ERR_SSL_BAD_PROTOCOL_VERSION) return "unsupported protocol";
    if (server && e == MBEDTLS_ERR_SSL_HANDSHAKE_FAILURE) return "no shared cipher";
    if (server && e == MBEDTLS_ERR_SSL_NO_CLIENT_CERTIFICATE) return "peer did not return a certificate";
    if (server && e == MBEDTLS_ERR_SSL_INVALID_RECORD && c->first.n >= 5) { if (!memcmp(f, "GET ", 4) || !memcmp(f, "POST ", 5) || !memcmp(f, "HEAD ", 5) || !memcmp(f, "PUT ", 4)) return "http request"; if (!memcmp(f, "CONNE", 5)) return "https proxy request"; }
    return err_text(e, b, n);
}
static int fail(lua_State *L, const char *what, int e) {
    char b[160]; lua_pushboolean(L, 0); if (e) lua_pushfstring(L, "%s (%s)", what, err_text(e, b, sizeof b)); else lua_pushstring(L, what); return 2;
}
/* The wait ended because the user pressed Stop: end the script here, as the engine does for LuaSocket. */
static int waited(lua_State *L, int n) { return moc_luasocket_stopping() ? luaL_error(L, "Đã dừng") : n; }
static int ok(lua_State *L) { lua_pushboolean(L, 1); return 1; }
/* Whole file, NUL-terminated for the PEM parser; *n counts the NUL. */
static unsigned char *slurp(const char *path, size_t *n) {
    char b[MOC_PATH_MAX]; FILE *f = fopen(moc_path_map(path, b), "rb"); if (!f) return NULL;
    unsigned char *p = NULL; size_t cap = 0, len = 0;
    for (;;) {
        if (len + 1 >= cap) { unsigned char *q = cap >= 16u << 20 ? NULL : realloc(p, cap = cap ? cap * 2 : 8192); if (!q) { free(p); fclose(f); errno = ENOMEM; return NULL; } p = q; }
        size_t r = fread(p + len, 1, cap - len - 1, f); if (!r) break; len += r;
    }
    int bad = ferror(f); fclose(f); if (bad) { free(p); errno = EIO; return NULL; }
    p[len] = 0; *n = len + 1; return p;
}
static void wipe(unsigned char *p, size_t n) { if (p) { mbedtls_platform_zeroize(p, n); free(p); } }
static int parse_certs(mbedtls_x509_crt *c, const unsigned char *p, size_t n) { return strstr((const char *)p, "-----BEGIN") ? mbedtls_x509_crt_parse(c, p, n) : mbedtls_x509_crt_parse_der(c, p, n - 1); }

/* ---------- cipher names: mbedTLS -> OpenSSL ---------- */
static void cipher_name(const char *m, char *o, size_t cap) {
    char t[128]; size_t n = 0;
    if (!strncmp(m, "TLS1-3-", 7)) { for (const char *s = "TLS-"; *s; ) t[n++] = *s++; for (m += 7; *m && n < sizeof t - 1; m++) t[n++] = *m; t[n] = 0; for (char *p = t; *p; p++) if (*p == '-') *p = '_'; snprintf(o, cap, "%s", t); return; }
    if (!strncmp(m, "TLS-", 4)) m += 4;
    if (!strncmp(m, "RSA-WITH-", 9)) m += 9;
    while (*m && n < sizeof t - 1) {
        if (!strncmp(m, "WITH-", 5)) { m += 5; continue; }
        if (!strncmp(m, "AES-", 4)) { memcpy(t + n, "AES", 3); n += 3; m += 4; continue; }
        if (!strncmp(m, "-CBC", 4)) { m += 4; continue; }
        if (!strcmp(m, "-SHA256") && n > 8 && !strncmp(t + n - 8, "POLY1305", 8)) break;
        t[n++] = *m++;
    }
    t[n] = 0; snprintf(o, cap, "%s", t);
}
static int cipher_match(const char *name, const char *want, size_t n) {           /* one word: a full name, or parts joined by '+' */
    if (n == 3 && !strncmp(want, "ALL", 3)) return 1;
    if ((n == 7 && !strncmp(want, "DEFAULT", 7)) || (n == 4 && !strncmp(want, "HIGH", 4))) return strstr(name, "NULL") == NULL;
    if (strlen(name) == n && !strncmp(name, want, n)) return 1;
    while (n) {
        size_t k = 0; while (k < n && want[k] != '+') k++;
        char w[32]; if (!k || k >= sizeof w) return 0; memcpy(w, want, k); w[k] = 0;
        const char *look = !strcmp(w, "AESGCM") ? "GCM" : !strcmp(w, "EECDH") || !strcmp(w, "kEECDH") || !strcmp(w, "ECDH") ? "ECDHE" : !strcmp(w, "aRSA") ? "RSA" : !strcmp(w, "aECDSA") ? "ECDSA" : !strcmp(w, "kRSA") ? "" : !strcmp(w, "eNULL") || !strcmp(w, "aNULL") ? "NULL" : w;
        if (!strcmp(w, "AES") ? !strstr(name, "AES") : !*look ? strstr(name, "ECDH") != NULL || strstr(name, "PSK") != NULL : !strstr(name, look)) return 0;
        want += k; n -= k; if (n) { want++; n--; }
    }
    return 1;
}
/* Keeps the other half (TLS 1.3 or older suites) of the list as it is. */
static int set_suites(Ctx *c, const char *list, int tls13) {
    const int *all = mbedtls_ssl_list_ciphersuites(); int out[128], n = 0, found = 0; const int *cur = c->has_suites ? c->suites : all;
    for (int i = 0; cur[i] && n < 126; i++) { const mbedtls_ssl_ciphersuite_t *s = mbedtls_ssl_ciphersuite_from_id(cur[i]); if (s && (!strncmp(mbedtls_ssl_ciphersuite_get_name(s), "TLS1-3", 6)) != tls13) out[n++] = cur[i]; }
    int first = n;
    for (const char *p = list; *p; ) {
        size_t k = strcspn(p, ":, "); const char *w = p; size_t wn = k; p += k; p += strspn(p, ":, "); if (!wn || *w == '@') continue;
        int drop = *w == '!' || *w == '-'; if (drop || *w == '+') { w++; wn--; }
        if (drop) { int m = first; for (int i = first; i < n; i++) { char nm[128]; cipher_name(mbedtls_ssl_get_ciphersuite_name(out[i]), nm, sizeof nm); if (!cipher_match(nm, w, wn)) out[m++] = out[i]; } n = m; continue; }
        for (int i = 0; all[i] && n < 126; i++) {
            const char *mn = mbedtls_ssl_get_ciphersuite_name(all[i]); char nm[128]; if ((!strncmp(mn, "TLS1-3", 6)) != tls13) continue;
            cipher_name(mn, nm, sizeof nm); if (!cipher_match(nm, w, wn)) continue;
            int seen = 0; for (int j = first; j < n; j++) seen |= out[j] == all[i];
            if (!seen) out[n++] = all[i];
        }
    }
    found = n - first; if (!found) return 0;
    memcpy(c->suites, out, (size_t)n * sizeof *out); c->suites[n] = 0; c->has_suites = 1; return 1;
}

/* ---------- context ---------- */
static const struct { const char *name; uint16_t id; } GROUPS[] = {
    {"X25519", MBEDTLS_SSL_IANA_TLS_GROUP_X25519}, {"P-256", MBEDTLS_SSL_IANA_TLS_GROUP_SECP256R1}, {"prime256v1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP256R1}, {"secp256r1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP256R1},
    {"P-384", MBEDTLS_SSL_IANA_TLS_GROUP_SECP384R1}, {"secp384r1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP384R1}, {"P-521", MBEDTLS_SSL_IANA_TLS_GROUP_SECP521R1}, {"secp521r1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP521R1},
    {"X448", MBEDTLS_SSL_IANA_TLS_GROUP_X448}, {"secp256k1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP256K1}, {"secp224r1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP224R1}, {"secp224k1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP224K1},
    {"prime192v1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP192R1}, {"secp192k1", MBEDTLS_SSL_IANA_TLS_GROUP_SECP192K1}, {"brainpoolP256r1", MBEDTLS_SSL_IANA_TLS_GROUP_BP256R1}, {"brainpoolP384r1", MBEDTLS_SSL_IANA_TLS_GROUP_BP384R1}, {"brainpoolP512r1", MBEDTLS_SSL_IANA_TLS_GROUP_BP512R1}, {NULL, 0}};
static uint16_t group_id(const char *n, size_t len) {                             /* 0 = not in this build */
    for (int i = 0; GROUPS[i].name; i++) if (strlen(GROUPS[i].name) == len && !strncmp(GROUPS[i].name, n, len)) {
        for (const mbedtls_ecp_curve_info *c = mbedtls_ecp_curve_list(); c->grp_id != MBEDTLS_ECP_DP_NONE; c++) if (c->tls_id == GROUPS[i].id) return GROUPS[i].id;
        return 0;
    }
    return 0;
}
static int ctx_gc(lua_State *L) {
    Ctx *c = CTX_CHECK(L); if (!c->ready) return 0; c->ready = 0;
    mbedtls_ssl_config_free(&c->conf); mbedtls_x509_crt_free(&c->ca); mbedtls_ctr_drbg_free(&c->rng); mbedtls_entropy_free(&c->entropy);
    for (int i = 0; i < c->npairs; i++) { mbedtls_x509_crt_free(&c->pairs[i]->crt); mbedtls_pk_free(&c->pairs[i]->key); free(c->pairs[i]); }
    c->npairs = 0; free(c->alpn_text); free(c->ciphers); free(c->ciphers13); free(c->curves); c->alpn_text = c->ciphers = c->ciphers13 = c->curves = NULL; lua_pushnil(L); lua_rawsetp(L, LUA_REGISTRYINDEX, c); return 0;
}
static int ctx_create(lua_State *L) {
    const char *p = luaL_checkstring(L, 1); int min = MBEDTLS_SSL_VERSION_TLS1_2, max = MBEDTLS_SSL_VERSION_TLS1_3, versions = MOC_TLS_OLD | MOC_TLS12 | MOC_TLS13;
    if (!strcmp(p, "tlsv1_2")) { max = min; versions = MOC_TLS12; } else if (!strcmp(p, "tlsv1_3")) { min = max; versions = MOC_TLS13; }
    else if (MOC_OTLS && (!strcmp(p, "tlsv1") || !strcmp(p, "tlsv1_1"))) versions = p[5] ? MOC_TLS11 : MOC_TLS10;
    else if (strcmp(p, "any") && strcmp(p, "sslv23")) { lua_pushnil(L); lua_pushfstring(L, "invalid protocol (%s)", p); return 2; }
    Ctx *c = lua_newuserdatauv(L, sizeof *c, 0); memset(c, 0, sizeof *c); luaL_setmetatable(L, CTX_MT);
    mbedtls_ssl_config_init(&c->conf); mbedtls_entropy_init(&c->entropy); mbedtls_ctr_drbg_init(&c->rng); mbedtls_x509_crt_init(&c->ca); c->ready = 1; c->min = min; c->max = max; c->versions = versions; c->depth = -1;
    int e = psa_crypto_init() == PSA_SUCCESS ? mbedtls_ctr_drbg_seed(&c->rng, mbedtls_entropy_func, &c->entropy, NULL, 0) : MBEDTLS_ERR_CTR_DRBG_ENTROPY_SOURCE_FAILED;
    if (e) { char b[160]; lua_pushnil(L); lua_pushfstring(L, "error creating context (%s)", err_text(e, b, sizeof b)); return 2; }
    lua_newtable(L); lua_rawsetp(L, LUA_REGISTRYINDEX, c); return 1;              /* callbacks of this context */
}
static int ctx_setmode(lua_State *L) {
    Ctx *c = CTX_CHECK(L); const char *m = luaL_checkstring(L, 2);
    c->mode = !strcmp(m, "server") ? MODE_SERVER : !strcmp(m, "client") ? MODE_CLIENT : MODE_INVALID; if (!c->mode) return fail(L, lua_pushfstring(L, "invalid mode (%s)", m), 0); return ok(L);
}
static Pair *pair_for(Ctx *c, int key) {                                          /* a key and its certificate share a slot, in either order */
    if (c->npairs) { Pair *p = c->pairs[c->npairs - 1]; if (key ? !p->has_key : !p->has_crt) return p; }
    if (c->npairs == 8) return NULL;
    Pair *p = calloc(1, sizeof *p); if (!p) return NULL; mbedtls_x509_crt_init(&p->crt); mbedtls_pk_init(&p->key); return c->pairs[c->npairs++] = p;
}
static int ctx_loadcert(lua_State *L) {
    Ctx *c = CTX_CHECK(L); size_t n; unsigned char *d = slurp(luaL_checkstring(L, 2), &n); if (!d) return fail(L, lua_pushfstring(L, "error loading certificate (%s)", strerror(errno)), 0);
    Pair *p = pair_for(c, 0); int e = p ? parse_certs(&p->crt, d, n) : MBEDTLS_ERR_X509_ALLOC_FAILED; free(d); if (e) return fail(L, "error loading certificate", e < 0 ? e : MBEDTLS_ERR_X509_INVALID_FORMAT); p->has_crt = 1; return ok(L);
}
static int ctx_loadkey(lua_State *L) {
    Ctx *c = CTX_CHECK(L); size_t n, pn = 0; const char *path = luaL_checkstring(L, 2), *pw = NULL; int kind = lua_type(L, 3);
    if (kind != LUA_TNIL && kind != LUA_TSTRING && kind != LUA_TFUNCTION) { lua_pushliteral(L, "invalid callback value"); return lua_error(L); }      /* as LuaSec: nil has to be written, a missing third argument is refused too */
    lua_settop(L, 3);
    if (lua_isfunction(L, 3)) { lua_pushvalue(L, 3); lua_call(L, 0, 1); if (lua_type(L, -1) == LUA_TSTRING) pw = lua_tolstring(L, -1, &pn); } else if (lua_type(L, 3) == LUA_TSTRING) pw = lua_tolstring(L, 3, &pn);
    unsigned char *d = slurp(path, &n); if (!d) return fail(L, lua_pushfstring(L, "error loading private key (%s)", strerror(errno)), 0);
    Pair *p = pair_for(c, 1); int e = p ? mbedtls_pk_parse_key(&p->key, d, strstr((char *)d, "-----BEGIN") ? n : n - 1, (const unsigned char *)pw, pn, mbedtls_ctr_drbg_random, &c->rng) : MBEDTLS_ERR_PK_ALLOC_FAILED;
    wipe(d, n); if (e) return fail(L, "error loading private key", e); p->has_key = 1; return ok(L);
}
static int ctx_checkkey(lua_State *L) {
    Ctx *c = CTX_CHECK(L); Pair *p = c->npairs ? c->pairs[c->npairs - 1] : NULL;
    lua_pushboolean(L, p && p->has_crt && p->has_key && !mbedtls_pk_check_pair(&p->crt.pk, &p->key, mbedtls_ctr_drbg_random, &c->rng)); return 1;
}
static int ctx_locations(lua_State *L) {
    Ctx *c = CTX_CHECK(L); const char *file = luaL_optstring(L, 2, NULL), *dir = luaL_optstring(L, 3, NULL); int got = 0;
    if (!file && !dir) return fail(L, "error loading CA locations (no such file)", 0);
    if (file) { size_t n; unsigned char *d = slurp(file, &n); if (!d) return fail(L, lua_pushfstring(L, "error loading CA locations (%s)", strerror(errno)), 0); int e = parse_certs(&c->ca, d, n); free(d); if (e < 0) return fail(L, "error loading CA locations", e); got = 1; }
    if (dir) { char b[MOC_PATH_MAX]; int e = mbedtls_x509_crt_parse_path(&c->ca, moc_path_map(dir, b)); if (e < 0) return fail(L, "error loading CA locations", e); got = 1; }
    if (got && c->ca.version) c->has_ca = 1; return ok(L);
}
static int keep_text(lua_State *L, char **slot, const char *s) { char *t = strdup(s); if (!t) return luaL_error(L, "out of memory"); free(*slot); *slot = t; return 1; }
/* A list of names. mbed: mbedTLS knows it. For an old version OpenSSL must know it. extra: a list that only OpenSSL knows makes the connection OpenSSL's; otherwise it is an error. */
static int list_ok(lua_State *L, Ctx *c, char **slot, const char *s, int mbed, int extra, int (*knows)(const char *)) {
    int old = !(c->versions & (MOC_TLS12 | MOC_TLS13)); if (mbed && !old) return keep_text(L, slot, s);
    if (!MOC_OTLS || (!old && !extra) || !knows(s)) return 0;
    if (!old) c->direct = 1;
    return keep_text(L, slot, s);
}
static int knows_12(const char *s) { return moc_otls_knows_ciphers(s, 0); }
static int knows_13(const char *s) { return moc_otls_knows_ciphers(s, 1); }
static int knows_curves(const char *s) { return moc_otls_knows_curves(s); }
static int ctx_setcipher(lua_State *L) { Ctx *c = CTX_CHECK(L); const char *s = luaL_checkstring(L, 2); return list_ok(L, c, &c->ciphers, s, set_suites(c, s, 0), 0, knows_12) ? ok(L) : fail(L, "error setting cipher list (no cipher match)", 0); }
static int ctx_setciphersuites(lua_State *L) { Ctx *c = CTX_CHECK(L); const char *s = luaL_checkstring(L, 2); return list_ok(L, c, &c->ciphers13, s, set_suites(c, s, 1), 0, knows_13) ? ok(L) : fail(L, "error setting cipher list (no cipher match)", 0); }
static int ctx_setdepth(lua_State *L) { CTX_CHECK(L)->depth = (int)luaL_checkinteger(L, 2); return ok(L); }
static int ctx_setverify(lua_State *L) {
    static const char *const names[] = {"none", "peer", "client_once", "fail_if_no_peer_cert", NULL}; Ctx *c = CTX_CHECK(L); int top = lua_gettop(L), f = 0;
    for (int i = 2; i <= top; i++) { const char *s = luaL_checkstring(L, i); int k = 0; while (names[k] && strcmp(names[k], s)) k++; if (!names[k]) return fail(L, lua_pushfstring(L, "invalid verify option (%s)", s), 0); f |= k == 1 ? VERIFY_PEER : k == 3 ? VERIFY_FAIL_IF_NO_CERT : 0; }
    c->verify = f; return ok(L);
}
static int ctx_setverifyext(lua_State *L) {
    Ctx *c = CTX_CHECK(L); int top = lua_gettop(L), f = 0;
    for (int i = 2; i <= top; i++) { const char *s = luaL_checkstring(L, i); if (!strcmp(s, "lsec_continue")) f |= EXT_CONTINUE; else if (!strcmp(s, "lsec_ignore_purpose")) f |= EXT_IGNORE_PURPOSE; else return fail(L, lua_pushfstring(L, "invalid verify option (%s)", s), 0); }
    c->ext = f; return ok(L);
}
static const char *const OPTIONS[] = {"all", "allow_no_dhe_kex", "allow_unsafe_legacy_renegotiation", "cipher_server_preference", "cisco_anyconnect", "cookie_exchange", "cryptopro_tlsext_bug", "dont_insert_empty_fragments", "enable_middlebox_compat", "ephemeral_rsa", "legacy_server_connect", "microsoft_big_sslv3_buffer",
    "microsoft_sess_id_bug", "msie_sslv2_rsa_padding", "netscape_ca_dn_bug", "netscape_challenge_bug", "netscape_demo_cipher_change_bug", "netscape_reuse_cipher_change_bug", "no_anti_replay", "no_compression", "no_dtls_mask", "no_dtlsv1", "no_dtlsv1_2", "no_encrypt_then_mac", "no_query_mtu", "no_renegotiation",
    "no_session_resumption_on_renegotiation", "no_ssl_mask", "no_sslv2", "no_sslv3", "no_ticket", "no_tlsv1", "no_tlsv1_1", "no_tlsv1_2", "no_tlsv1_3", "pkcs1_check_1", "pkcs1_check_2", "prioritize_chacha", "safari_ecdhe_ecdsa_bug", "single_dh_use", "single_ecdh_use", "ssleay_080_client_dh_bug", "sslref2_reuse_cert_type_bug",
    "tls_block_padding_bug", "tls_d5_bug", "tls_rollback_bug", "tlsext_padding", NULL};
static int ctx_setoptions(lua_State *L) {                                         /* most names switch off things mbedTLS never does; the version limits are applied */
    Ctx *c = CTX_CHECK(L); int top = lua_gettop(L);
    for (int i = 2; i <= top; i++) {
        const char *s = luaL_checkstring(L, i); int k = 0; while (OPTIONS[k] && strcmp(OPTIONS[k], s)) k++; if (!OPTIONS[k]) return fail(L, lua_pushfstring(L, "invalid option (%s)", s), 0);
        if (!strcmp(s, "no_tlsv1_2")) c->min = MBEDTLS_SSL_VERSION_TLS1_3; else if (!strcmp(s, "no_tlsv1_3")) c->max = MBEDTLS_SSL_VERSION_TLS1_2;
        c->versions &= ~(!strcmp(s, "no_tlsv1") ? MOC_TLS10 : !strcmp(s, "no_tlsv1_1") ? MOC_TLS11 : !strcmp(s, "no_tlsv1_2") ? MOC_TLS12 : !strcmp(s, "no_tlsv1_3") ? MOC_TLS13 : 0);
    }
    return ok(L);
}
static int ctx_setcurveslist(lua_State *L) {
    Ctx *c = CTX_CHECK(L); int n = 0, all = 1; const char *s = luaL_checkstring(L, 2);
    for (const char *p = s; *p && all; ) { size_t k = strcspn(p, ":"); uint16_t g = group_id(p, k); if (!g || n == 15) { all = 0; break; } c->groups[n++] = g; p += k; if (*p) p++; }
    if (!list_ok(L, c, &c->curves, s, all && n, 1, knows_curves)) return fail(L, "unknown elliptic curve", 0);
    if (!all || !n) { c->has_groups = 0; return ok(L); }
    c->groups[n] = 0; c->has_groups = 1; return ok(L);
}
static int alpn_wire(lua_State *L, Ctx *c, const char *w, size_t n) {
    char *t = malloc(n + 2); if (!t) return luaL_error(L, "out of memory"); int k = 0; size_t i = 0, o = 0;
    while (i < n && k < 16) { size_t len = (unsigned char)w[i++]; if (!len || len > n - i) break; c->alpn[k++] = t + o; memcpy(t + o, w + i, len); o += len; t[o++] = 0; i += len; }
    c->alpn[k] = NULL; free(c->alpn_text); c->alpn_text = t; return k > 0;
}
static int ctx_setalpn(lua_State *L) { size_t n; const char *w = luaL_checklstring(L, 2, &n); return alpn_wire(L, CTX_CHECK(L), w, n) ? ok(L) : fail(L, "error setting ALPN ((null))", 0); }
static int ctx_setalpncb(lua_State *L) {
    Ctx *c = CTX_CHECK(L); luaL_checktype(L, 2, LUA_TFUNCTION); lua_pushvalue(L, 2); lua_pushliteral(L, ""); lua_call(L, 1, 1);
    size_t n; const char *w = lua_type(L, -1) == LUA_TSTRING ? lua_tolstring(L, -1, &n) : NULL; if (w) alpn_wire(L, c, w, n); return ok(L);
}
static int keep_cb(lua_State *L, const char *name) { Ctx *c = CTX_CHECK(L); luaL_checktype(L, 2, LUA_TFUNCTION); lua_rawgetp(L, LUA_REGISTRYINDEX, c); lua_pushvalue(L, 2); lua_setfield(L, -2, name); return ok(L); }
static int ctx_setclientpskcb(lua_State *L) { return keep_cb(L, "client_psk"); }
static int ctx_setserverpskcb(lua_State *L) { return keep_cb(L, "server_psk"); }
static int ctx_setpskhint(lua_State *L) { CTX_CHECK(L); luaL_checkstring(L, 2); return ok(L); }     /* TLS 1.2 only, informative; mbedTLS sends none */
static int ctx_setdhparam(lua_State *L) { CTX_CHECK(L); return 0; }                                  /* no DHE suites in this build: never needed */
static int ctx_setdane(lua_State *L) { return luaL_error(L, "DANE is not supported"); }              /* never ignored silently: it is a security setting */
static int ctx_tostring(lua_State *L) { lua_pushfstring(L, "SSL context: %p", (void *)CTX_CHECK(L)); return 1; }

/* ---------- Names of a certificate, by the rules of OpenSSL's X509_check_host (every answer below was compared with the original, 2026-12-28) ---------- */
#define HOST_NO_WILDCARDS 1
#define HOST_ALWAYS_SUBJECT 2
#define HOST_NEVER_SUBJECT 4
#define HOST_NO_PARTIAL 8
#define HOST_MULTI_LABEL 16
#define HOST_SINGLE_LABEL 32
static int low(unsigned char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int alnum(unsigned char c) { return (low(c) >= 'a' && low(c) <= 'z') || (c >= '0' && c <= '9'); }
static int idna(const unsigned char *p, size_t n) { return n >= 4 && low(p[0]) == 'x' && low(p[1]) == 'n' && p[2] == '-' && p[3] == '-'; }
static int name_eq(const unsigned char *a, size_t n, const unsigned char *b, size_t m) {
    if (n != m) return 0;
    for (size_t i = 0; i < n; i++) if (!a[i] || low(a[i]) != low(b[i])) return 0;
    return 1;
}
/* The only star of a pattern: in the first label, at its start or end, two dots or more behind it. NULL: the pattern is a plain name. */
static const unsigned char *name_star(const unsigned char *p, size_t n, unsigned rules) {
    const unsigned char *star = NULL; int start = 1, hyphen = 0, coded = 0, dots = 0;
    for (size_t i = 0; i < n; i++) {
        if (p[i] == '*') {
            int last = i + 1 == n || p[i + 1] == '.';
            if (star || coded || dots || (!start && !last) || (rules & HOST_NO_PARTIAL && !(start && last))) return NULL;
            star = p + i; start = 0;
        } else if (alnum(p[i])) { if (start && idna(p + i, n - i)) coded = 1; start = hyphen = 0; }
        else if (p[i] == '.') { if (start || hyphen) return NULL; start = 1; coded = 0; dots++; }
        else if (p[i] == '-') { if (start) return NULL; hyphen = 1; }
        else return NULL;
    }
    return start || hyphen || dots < 2 ? NULL : star;
}
/* One name of the certificate against a host name. A host name that starts with a dot stands for everything below it. */
static int name_match(const unsigned char *p, size_t n, const char *name, size_t m, unsigned rules) {
    const unsigned char *h = (const unsigned char *)name, *star;
    if (!n || !m) return 0;
    if (m > 1 && h[0] == '.') {
        while (n > m && *p && !(rules & HOST_SINGLE_LABEL && *p == '.')) p++, n--;
        return name_eq(p, n, h, m);
    }
    if (rules & HOST_NO_WILDCARDS || !(star = name_star(p, n, rules))) return name_eq(p, n, h, m);
    size_t before = (size_t)(star - p), after = n - before - 1; if (m < before + after || !name_eq(p, before, h, before) || !name_eq(star + 1, after, h + m - after, after)) return 0;
    const unsigned char *a = h + before, *z = h + m - after; int whole = !before && star[1] == '.';
    if (whole ? a == z : idna(h, m)) return 0;
    if (z == a + 1 && *a == '*') return 1;
    for (; a < z; a++) if (!alnum(*a) && *a != '-' && !(whole && rules & HOST_MULTI_LABEL && *a == '.')) return 0;
    return 1;
}
static int cert_named(const mbedtls_x509_crt *x, const char *host, size_t m, unsigned rules) {
    int dns = 0;
    for (const mbedtls_x509_sequence *q = &x->subject_alt_names; q && q->buf.p; q = q->next)
        if (q->buf.tag == (MBEDTLS_ASN1_CONTEXT_SPECIFIC | 2)) { dns = 1; if (name_match(q->buf.p, q->buf.len, host, m, rules)) return 1; }
    if (rules & HOST_NEVER_SUBJECT || (dns && !(rules & HOST_ALWAYS_SUBJECT))) return 0;
    for (const mbedtls_x509_name *n = &x->subject; n; n = n->next)
        if (n->oid.p && MBEDTLS_OID_CMP(MBEDTLS_OID_AT_CN, &n->oid) == 0 && name_match(n->val.p, n->val.len, host, m, rules)) return 1;
    return 0;
}
/* The bytes of an address, 0 when the text is a name. Zeros in front are allowed, as in the original. */
static size_t host_ip(const char *t, unsigned char *ip) {
    int a[4], end = 0; if (sscanf(t, "%3d.%3d.%3d.%3d%n", a, a + 1, a + 2, a + 3, &end) != 4 || t[end]) return inet_pton(AF_INET6, t, ip) == 1 ? 16 : 0;
    for (int i = 0; i < 4; i++) { if (a[i] < 0 || a[i] > 255) return 0; ip[i] = (unsigned char)a[i]; } return 4;
}
/* What sethost asks for: an address is looked for among the addresses only. */
static int cert_serves(const mbedtls_x509_crt *x, const char *host, unsigned rules) {
    unsigned char ip[16]; size_t n = host_ip(host, ip); if (!n) return cert_named(x, host, strlen(host), rules);
    for (const mbedtls_x509_sequence *q = &x->subject_alt_names; q && q->buf.p; q = q->next) if (q->buf.tag == (MBEDTLS_ASN1_CONTEXT_SPECIFIC | 7) && q->buf.len == n && !memcmp(q->buf.p, ip, n)) return 1;
    return 0;
}
/* Errors of the chain are kept per depth. The name is compared only when the script asked for it with sethost: what mbedTLS says about the name sent with sni() is dropped. */
static int verify_cb(void *p, mbedtls_x509_crt *crt, int depth, uint32_t *flags) {
    Conn *c = p; *flags &= ~(uint32_t)MBEDTLS_X509_BADCERT_CN_MISMATCH; if (c->ctx->ext & EXT_IGNORE_PURPOSE) *flags &= ~(uint32_t)(MBEDTLS_X509_BADCERT_KEY_USAGE | MBEDTLS_X509_BADCERT_EXT_KEY_USAGE | MBEDTLS_X509_BADCERT_NS_CERT_TYPE);
    if (c->ctx->depth >= 0 && depth > c->ctx->depth + 1) *flags |= MBEDTLS_X509_BADCERT_OTHER;
    if (!depth && c->host && !cert_serves(crt, c->host, c->host_rules)) *flags |= MBEDTLS_X509_BADCERT_CN_MISMATCH;
    if (depth >= 0 && depth < 10) { c->flags[depth] = *flags; c->own[depth] = crt->issuer_raw.len == crt->subject_raw.len && !memcmp(crt->issuer_raw.p, crt->subject_raw.p, crt->subject_raw.len); if (depth >= c->nflags) c->nflags = depth + 1; } return 0;
}
static int psk_cb(void *p, mbedtls_ssl_context *ssl, const unsigned char *id, size_t n) {
    Ctx *c = p; lua_State *L = c->L; int top = lua_gettop(L), rc = -1;
    lua_rawgetp(L, LUA_REGISTRYINDEX, c); lua_getfield(L, -1, "server_psk"); lua_pushlstring(L, (const char *)id, n); lua_pushinteger(L, MBEDTLS_PSK_MAX_LEN);
    if (!lua_pcall(L, 2, 1, 0) && lua_type(L, -1) == LUA_TSTRING) { size_t k; const char *s = lua_tolstring(L, -1, &k); rc = k && k <= MBEDTLS_PSK_MAX_LEN ? mbedtls_ssl_set_hs_psk(ssl, (const unsigned char *)s, k) : -1; }
    lua_settop(L, top); return rc;
}
static int ctx_finish(lua_State *L, Ctx *c) {                                     /* everything set so far -> mbedtls_ssl_config; once, at the first connection */
    if (c->ready == 2) return 0; int server = c->mode == MODE_SERVER, e = mbedtls_ssl_config_defaults(&c->conf, server ? MBEDTLS_SSL_IS_SERVER : MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT);
    if (e) return e;
    mbedtls_ssl_conf_rng(&c->conf, mbedtls_ctr_drbg_random, &c->rng); mbedtls_ssl_conf_min_tls_version(&c->conf, c->min); mbedtls_ssl_conf_max_tls_version(&c->conf, c->max);
    if (c->has_suites) mbedtls_ssl_conf_ciphersuites(&c->conf, c->suites);
    if (c->has_groups) mbedtls_ssl_conf_groups(&c->conf, c->groups);
    if (c->has_ca) mbedtls_ssl_conf_ca_chain(&c->conf, &c->ca, NULL);
    /* "none" on a client still records the result for getpeerverification(), as OpenSSL does. A server asks for a certificate only when told to. */
    mbedtls_ssl_conf_authmode(&c->conf, !(c->verify & VERIFY_PEER) ? (server ? MBEDTLS_SSL_VERIFY_NONE : MBEDTLS_SSL_VERIFY_OPTIONAL) : (c->ext & EXT_CONTINUE) || (server && !(c->verify & VERIFY_FAIL_IF_NO_CERT)) ? MBEDTLS_SSL_VERIFY_OPTIONAL : MBEDTLS_SSL_VERIFY_REQUIRED);
    for (int i = 0; i < c->npairs; i++) if (c->pairs[i]->has_crt && c->pairs[i]->has_key) if ((e = mbedtls_ssl_conf_own_cert(&c->conf, &c->pairs[i]->crt, &c->pairs[i]->key))) return e;
    if (c->alpn[0]) if ((e = mbedtls_ssl_conf_alpn_protocols(&c->conf, (const char **)c->alpn))) return e;
    lua_rawgetp(L, LUA_REGISTRYINDEX, c);
    if (server && lua_getfield(L, -1, "server_psk") == LUA_TFUNCTION) mbedtls_ssl_conf_psk_cb(&c->conf, psk_cb, c);
    lua_settop(L, lua_gettop(L) - (server ? 2 : 1)); c->ready = 2; return 0;
}

/* ---------- connection ---------- */
static int sock_send(void *p, const unsigned char *b, size_t n) {
    Conn *c = p; ssize_t r = send(c->sock, b, n, 0
#ifdef MSG_NOSIGNAL
        | MSG_NOSIGNAL
#endif
        ); if (r >= 0) return (int)r; c->os = errno; return errno == EAGAIN || errno == EINTR ? MBEDTLS_ERR_SSL_WANT_WRITE : -0x004E;
}
static int bio_send(void *p, const unsigned char *b, size_t n) { return moc_flight_send(&((Conn *)p)->flight, p, sock_send, b, n); }
static int bio_recv(void *p, unsigned char *b, size_t n) { Conn *c = p; int e = moc_flight_flush(&c->flight, c, sock_send); if (e) return e; ssize_t r = recv(c->sock, b, n, 0); if (r > 0) { moc_otls_note(&c->first, b, (size_t)r); return (int)r; } if (!r) return MBEDTLS_ERR_SSL_CONN_EOF; return errno == EAGAIN || errno == EINTR ? MBEDTLS_ERR_SSL_WANT_READ : -0x004C; }
static const char *io_text(void *p, int e) {
    static _Thread_local char b[160]; Conn *c = p; if (e != SSL_FAIL) return socket_strerror(e);
    if (c->err == MBEDTLS_ERR_SSL_WANT_READ) return "wantread";
    if (c->err == MBEDTLS_ERR_SSL_WANT_WRITE) return "wantwrite";
    if (c->err == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY || c->err == -0x0050) return "closed";
    return c->err == OLD_FAIL ? c->why : conn_text(c, b, sizeof b);
}
/* 0 = try again, otherwise the I/O result to return */
static int settle(Conn *c, int e, p_timeout tm) {
    c->err = e;
    if (e == MBEDTLS_ERR_SSL_RECEIVED_NEW_SESSION_TICKET) return 0;
    if (e == -0x004E && c->os) return c->os;                                                             /* "Broken pipe", as LuaSec */
    if (e != MBEDTLS_ERR_SSL_WANT_READ && e != MBEDTLS_ERR_SSL_WANT_WRITE) return e == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY || e == MBEDTLS_ERR_SSL_CONN_EOF || e == -0x004C || e == -0x004E ? IO_CLOSED : SSL_FAIL;
    int r = socket_waitfd(&c->sock, e == MBEDTLS_ERR_SSL_WANT_READ ? WAITFD_R : WAITFD_W, tm); return r == IO_DONE ? 0 : r == IO_TIMEOUT ? SSL_FAIL : r;
}
/* The results of oldtls.h in the numbers that settle() and io_text() know. */
static int older(Conn *c, int r) {
    if (r == MOC_OTLS_READ) return MBEDTLS_ERR_SSL_WANT_READ;
    if (r == MOC_OTLS_WRITE) return MBEDTLS_ERR_SSL_WANT_WRITE;
    if (r == MOC_OTLS_END) return MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY;
    if (r == MOC_OTLS_CUT) return MBEDTLS_ERR_SSL_CONN_EOF;
    if (c->refused) return MBEDTLS_ERR_X509_CERT_VERIFY_FAILED;
    if (c->os) return c->os < 0 ? -0x004C : -0x004E;
    snprintf(c->why, sizeof c->why, "%s", moc_otls_why(c->old)); return OLD_FAIL;
}
static int tls_write(Conn *c, const void *d, size_t n) { if (!c->old) return mbedtls_ssl_write(&c->ssl, d, n); c->os = 0; int r = moc_otls_write(c->old, d, n); return r > 0 || !n ? r : older(c, r); }
static int tls_read(Conn *c, void *d, size_t n) { if (!c->old) return mbedtls_ssl_read(&c->ssl, d, n); c->os = 0; int r = moc_otls_read(c->old, d, n); return r > 0 ? r : older(c, r); }
static int conn_out(void *p, const char *d, size_t n, size_t *sent, p_timeout tm) {
    Conn *c = p; *sent = 0; if (c->state != CONNECTED) return IO_CLOSED;
    for (;;) { int r = tls_write(c, d, n); if (r >= 0) { *sent = (size_t)r; return IO_DONE; } if ((r = settle(c, r, tm))) return r; }
}
static int conn_in(void *p, char *d, size_t n, size_t *got, p_timeout tm) {
    Conn *c = p; *got = 0; if (c->state != CONNECTED) return IO_CLOSED;
    for (;;) { int r = tls_read(c, d, n); if (r > 0) { *got = (size_t)r; return IO_DONE; } if (!r) return IO_CLOSED; if ((r = settle(c, r, tm))) return r; }
}
static int core_create(lua_State *L) {
    Ctx *x = luaL_testudata(L, 1, CTX_MT); if (!x || !x->ready) return luaL_argerror(L, 1, "invalid context"); if (!x->mode) { lua_pushnil(L); lua_pushliteral(L, "invalid mode"); return 2; }
    Conn *c = lua_newuserdatauv(L, sizeof *c, 1); memset(c, 0, sizeof *c); c->sock = SOCKET_INVALID; c->ctx = x; mbedtls_ssl_init(&c->ssl); mbedtls_x509_crt_init(&c->peer); c->alive = 1; luaL_setmetatable(L, CONN_MT);
    lua_newtable(L); lua_pushvalue(L, 1); lua_setfield(L, -2, "context"); lua_setiuservalue(L, -2, 1);       /* the context lives as long as the connection */
    int e = ctx_finish(L, x); if (!e) e = mbedtls_ssl_setup(&c->ssl, &x->conf); if (!e) e = mbedtls_ssl_set_hostname(&c->ssl, NULL);
    if (e) { char b[160]; lua_pushnil(L); lua_pushfstring(L, "error creating SSL object (%s)", err_text(e, b, sizeof b)); return 2; }
    mbedtls_ssl_set_verify(&c->ssl, verify_cb, c); mbedtls_ssl_set_bio(&c->ssl, c, bio_send, bio_recv, NULL);
    io_init(&c->io, (p_send)conn_out, (p_recv)conn_in, (p_error)io_text, c); timeout_init(&c->tm, -1, -1); buffer_init(&c->buf, &c->io, &c->tm); return 1;
}
static int conn_close(lua_State *L) {
    Conn *c = CONN_CHECK(L); if (c->state == CONNECTED) { if (c->old) moc_otls_bye(c->old); else mbedtls_ssl_close_notify(&c->ssl); }                      /* non-blocking: one try */
    if (c->sock != SOCKET_INVALID) socket_destroy(&c->sock);
    c->state = CLOSED; if (c->alive) { c->alive = 0; lua_pushnil(L); lua_rawsetp(L, LUA_REGISTRYINDEX, &c->ssl); mbedtls_ssl_free(&c->ssl); mbedtls_x509_crt_free(&c->peer); if (c->old) moc_otls_free(c->old); } c->old = NULL; moc_flight_drop(&c->flight); free(c->sni); free(c->name); free(c->host); c->sni = c->name = c->host = NULL; return 0;
}
/* ---------- TLS 1.0 and 1.1 (oldtls.h) ---------- */
static long old_send(void *p, const void *b, size_t n) { Conn *c = p; int r = bio_send(c, b, n); if (r > 0) c->os = 0; return r > 0 ? r : r == MBEDTLS_ERR_SSL_WANT_WRITE ? (c->os = 0, MOC_OTLS_WRITE) : MOC_OTLS_BAD; }
static long old_recv(void *p, void *b, size_t n) { int r = bio_recv(p, b, n); if (r > 0) return r; if (r == MBEDTLS_ERR_SSL_CONN_EOF) return 0; if (r == MBEDTLS_ERR_SSL_WANT_READ) return MOC_OTLS_READ; ((Conn *)p)->os = -1; return MOC_OTLS_BAD; }
/* What mbedtls_ssl_verify_certificate does in a handshake of mbedTLS, with the settings ctx_finish makes. */
static int old_verify(void *p, const unsigned char *const *der, const size_t *len, int n, int use) {
    Conn *c = p; Ctx *x = c->ctx; int server = x->mode == MODE_SERVER, e = 0; uint32_t f = 0; mbedtls_x509_crt_free(&c->peer); mbedtls_x509_crt_init(&c->peer); c->nflags = 0; c->refused = 1; c->verdict = (uint32_t)-1;
    for (int i = 0; i < n && !e; i++) if ((e = mbedtls_x509_crt_parse_der(&c->peer, der[i], len[i])) == MBEDTLS_ERR_X509_UNKNOWN_SIG_ALG + MBEDTLS_ERR_OID_NOT_FOUND && i) e = 0;
    if (e) return 0;
    e = mbedtls_x509_crt_verify(&c->peer, x->has_ca ? &x->ca : NULL, NULL, NULL, &f, verify_cb, c); if (e && e != MBEDTLS_ERR_X509_CERT_VERIFY_FAILED) return 0;
    if (mbedtls_x509_crt_check_key_usage(&c->peer, use == MOC_OTLS_USE_ENCRYPT ? MBEDTLS_X509_KU_KEY_ENCIPHERMENT : MBEDTLS_X509_KU_DIGITAL_SIGNATURE)) f |= MBEDTLS_X509_BADCERT_KEY_USAGE;
    if (server ? mbedtls_x509_crt_check_extended_key_usage(&c->peer, MBEDTLS_OID_CLIENT_AUTH, MBEDTLS_OID_SIZE(MBEDTLS_OID_CLIENT_AUTH)) : mbedtls_x509_crt_check_extended_key_usage(&c->peer, MBEDTLS_OID_SERVER_AUTH, MBEDTLS_OID_SIZE(MBEDTLS_OID_SERVER_AUTH))) f |= MBEDTLS_X509_BADCERT_EXT_KEY_USAGE;
    c->verdict = f; int must = x->verify & VERIFY_PEER && !(x->ext & EXT_CONTINUE) && (!server || x->verify & VERIFY_FAIL_IF_NO_CERT); if (must && (f || !x->has_ca)) return 0;
    c->refused = 0; return 1;
}
static int give_pair(moc_otls *o, Pair *p) {
    const unsigned char *der[16]; size_t len[16]; int n = 0; unsigned char *b = malloc(16384); if (!b) return 0;
    for (const mbedtls_x509_crt *x = &p->crt; x && x->raw.p && n < 16; x = x->next, n++) { der[n] = x->raw.p; len[n] = x->raw.len; }
    int k = mbedtls_pk_write_key_der(&p->key, b, 16384), r = k > 0 && moc_otls_identity(o, der, len, n, b + 16384 - k, (size_t)k); wipe(b, 16384); return r;
}
static Ctx *ctx_named(Conn *c, void *key, const char *name, size_t n) {           /* the context a server keeps for this name; leaves nothing on the stack */
    lua_State *L = c->ctx->L; int top = lua_gettop(L); Ctx *x = NULL; free(c->sni); if ((c->sni = malloc(n + 1))) { memcpy(c->sni, name, n); c->sni[n] = 0; }
    if (lua_rawgetp(L, LUA_REGISTRYINDEX, key) == LUA_TTABLE) { lua_pushlstring(L, name, n); lua_gettable(L, -2); x = luaL_testudata(L, -1, CTX_MT); }
    lua_settop(L, top); return x && x->npairs ? x : NULL;
}
static int old_named(void *p, moc_otls *o, const char *name) {
    Conn *c = p; Ctx *x = ctx_named(c, &c->ssl, name, strlen(name)); if (!x) return !c->sni_strict;
    int r = 1; moc_otls_forget(o); for (int i = 0; i < x->npairs && r; i++) if (x->pairs[i]->has_crt && x->pairs[i]->has_key) r = give_pair(o, x->pairs[i]); return r;
}
static int has_psk(lua_State *L, Ctx *c) { lua_rawgetp(L, LUA_REGISTRYINDEX, c); int r = lua_getfield(L, -1, c->mode == MODE_SERVER ? "server_psk" : "client_psk") == LUA_TFUNCTION; lua_pop(L, 2); return r; }
static int go_old(Conn *c) {                                                      /* the rest of this connection is OpenSSL's; 0, or an error for settle() */
    Ctx *x = c->ctx; unsigned char w[512]; size_t n = 0; for (int i = 0; x->alpn[i]; i++) { size_t k = strlen(x->alpn[i]); if (k > 255 || n + k + 1 > sizeof w) break; w[n++] = (unsigned char)k; memcpy(w + n, x->alpn[i], k); n += k; }
    moc_otls_conf f = {.server = x->mode == MODE_SERVER, .versions = x->versions, .ask = x->verify & VERIFY_PEER, .demand = x->verify & VERIFY_FAIL_IF_NO_CERT, .ciphers = x->ciphers, .suites = x->ciphers13, .curves = x->curves, .name = x->mode == MODE_CLIENT ? c->name : NULL,
        .alpn = w, .alpn_len = n, .io = c, .send = old_send, .recv = old_recv, .verify = old_verify, .named = old_named};
    c->verdict = (uint32_t)-1; c->os = 0; if (!(c->old = moc_otls_new(&f, c->why, sizeof c->why))) return OLD_FAIL;
    for (int i = 0; i < x->npairs; i++) if (x->pairs[i]->has_crt && x->pairs[i]->has_key && !give_pair(c->old, x->pairs[i])) { snprintf(c->why, sizeof c->why, "%s", moc_otls_why(c->old)); return OLD_FAIL; }
    c->way = OLDER; return 0;
}
/* Nothing but the coming handshake uses this TCP connection? Asked before the first byte. Not known = no. */
static int untouched(int fd) {
#ifdef TCP_CONNECTION_INFO
    struct tcp_connection_info i; socklen_t n = sizeof i; memset(&i, 0, sizeof i); return !getsockopt(fd, IPPROTO_TCP, TCP_CONNECTION_INFO, &i, &n) && n == sizeof i && !i.tcpi_txbytes && !i.tcpi_rxbytes;
#elif defined(__linux__)
    uint64_t i[32]; socklen_t n = sizeof i; memset(i, 0, sizeof i); return !getsockopt(fd, IPPROTO_TCP, TCP_INFO, i, &n) && n >= 208 && !i[16] && !i[25];      /* tcpi_bytes_received, tcpi_bytes_sent of linux/tcp.h, which cannot be included beside netinet/tcp.h */
#else
    (void)fd; return 0;
#endif
}
/* A second connection to the same address, from the same local address, in place of the first one: the descriptor keeps its number, so the script, select and copas notice nothing. */
static int renew(Conn *c) {
    struct sockaddr_storage to, from; socklen_t n = sizeof to, m = sizeof from; int on = 0, one = 1; socklen_t k = sizeof on;
    if (getpeername(c->sock, (struct sockaddr *)&to, &n) || getsockname(c->sock, (struct sockaddr *)&from, &m) || (to.ss_family != AF_INET && to.ss_family != AF_INET6)) return 0;
    int fd = socket(to.ss_family, SOCK_STREAM, 0); if (fd < 0) return 0;
    if (from.ss_family == AF_INET) ((struct sockaddr_in *)&from)->sin_port = 0; else ((struct sockaddr_in6 *)&from)->sin6_port = 0;
    static const int copy[][2] = {{IPPROTO_TCP, TCP_NODELAY}, {SOL_SOCKET, SO_KEEPALIVE}};
    for (size_t i = 0; i < 2; i++) if (!getsockopt(c->sock, copy[i][0], copy[i][1], &on, &k) && on) setsockopt(fd, copy[i][0], copy[i][1], &one, sizeof one);
#ifdef SO_NOSIGPIPE
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#endif
    int own = fcntl(c->sock, F_GETFD), bad = fcntl(fd, F_SETFL, O_NONBLOCK) || bind(fd, (struct sockaddr *)&from, m) || (connect(fd, (struct sockaddr *)&to, n) && errno != EINPROGRESS) || dup2(fd, c->sock) < 0;
    close(fd); if (!bad && own > 0) fcntl(c->sock, F_SETFD, own);
    return !bad;
}
/* One step of the handshake, in the numbers of mbedTLS. */
static int shake(lua_State *L, Conn *c) {
    Ctx *x = c->ctx; int old = x->versions & MOC_TLS_OLD, server = x->mode == MODE_SERVER, e;
    if (c->way == FIRST) {
        if (x->direct || !(x->versions & (MOC_TLS12 | MOC_TLS13))) {
            if (!MOC_OTLS || has_psk(L, x)) { snprintf(c->why, sizeof c->why, "%s", "pre-shared keys need TLS 1.2 or later and curves of mbedTLS"); return OLD_FAIL; }
            if ((e = go_old(c))) return e;
        } else if (!old || !MOC_OTLS || has_psk(L, x)) c->way = NEWER;
        else if (server) {
            unsigned char b[11]; ssize_t n = recv(c->sock, b, sizeof b, MSG_PEEK); if (n < 0 && (errno == EAGAIN || errno == EINTR)) return MBEDTLS_ERR_SSL_WANT_READ;
            if (n == sizeof b && moc_otls_old_hello(b, sizeof b)) { if ((e = go_old(c))) return e; } else c->way = NEWER;
        } else { c->fresh = untouched(c->sock); c->way = NEWER; }
    }
    if (c->way == NEWER) {
        e = moc_flight_handshake(&c->flight, &c->ssl, c, sock_send); if (!e || e == MBEDTLS_ERR_SSL_WANT_READ || e == MBEDTLS_ERR_SSL_WANT_WRITE || !c->fresh || !moc_otls_refused(&c->first, x->versions) || !renew(c)) return e;
        moc_flight_drop(&c->flight); c->way = DIALING; return MBEDTLS_ERR_SSL_WANT_WRITE;
    }
    if (c->way == DIALING) {
        struct sockaddr_storage a; socklen_t n = sizeof a, k = sizeof e; if (getsockopt(c->sock, SOL_SOCKET, SO_ERROR, &e, &k)) e = errno;
        if (e) { c->os = e; return -0x004E; }
        if (getpeername(c->sock, (struct sockaddr *)&a, &n)) return MBEDTLS_ERR_SSL_WANT_WRITE;                       /* woken up too early */
        if ((e = go_old(c))) return e;
    }
    c->os = 0; e = moc_otls_handshake(c->old); return e == 1 ? 0 : older(c, e);
}
static int conn_handshake(lua_State *L) {
    Conn *c = CONN_CHECK(L); p_timeout tm = timeout_markstart(&c->tm); int r = IO_CLOSED; c->ctx->L = L;
    if (c->state == CLOSED) goto out;
    if (c->ctx->mode == MODE_CLIENT) {
        lua_rawgetp(L, LUA_REGISTRYINDEX, c->ctx);
        if (lua_getfield(L, -1, "client_psk") == LUA_TFUNCTION) {
            lua_pushnil(L); lua_pushinteger(L, 128); lua_pushinteger(L, MBEDTLS_PSK_MAX_LEN); lua_call(L, 3, 2); size_t in, kn; const char *id = lua_tolstring(L, -2, &in), *k = lua_tolstring(L, -1, &kn);
            if (!id || !k || mbedtls_ssl_conf_psk(&c->ctx->conf, (const unsigned char *)k, kn, (const unsigned char *)id, in)) return fail(L, "PSK callback gave no usable key", 0);
            lua_pushnil(L); lua_setfield(L, -4, "client_psk"); lua_pop(L, 1);
        }
        lua_pop(L, 2);
    }
    for (;;) { int e = shake(L, c); if (!e) { c->state = CONNECTED; c->err = 0; return ok(L); } if ((r = settle(c, e, tm))) break; }
    if (!c->old && c->err == MBEDTLS_ERR_SSL_NO_CLIENT_CERTIFICATE && mbedtls_ssl_get_version_number(&c->ssl) == MBEDTLS_SSL_VERSION_TLS1_2) mbedtls_ssl_send_alert_message(&c->ssl, MBEDTLS_SSL_ALERT_LEVEL_FATAL, MBEDTLS_SSL_ALERT_MSG_HANDSHAKE_FAILURE);      /* mbedTLS says nothing here and the client would wait */
    if (c->err == MBEDTLS_ERR_SSL_CONN_EOF) { lua_pushboolean(L, 0); lua_pushliteral(L, "System error"); return waited(L, 2); }      /* LuaSec with OpenSSL 1.1.1, the original: the peer hung up in the handshake */
out: lua_pushboolean(L, 0); lua_pushstring(L, io_text(c, r)); return waited(L, 2);
}
static int core_setfd(lua_State *L) { Conn *c = CONN_CHECK(L); if (c->state != NEW) return luaL_argerror(L, 1, "invalid SSL object state"); c->sock = (t_socket)luaL_checkinteger(L, 2); socket_setnonblocking(&c->sock); return 0; }
static int conn_send(lua_State *L) { return waited(L, buffer_meth_send(L, &CONN_CHECK(L)->buf)); }
static int conn_receive(lua_State *L) { return waited(L, buffer_meth_receive(L, &CONN_CHECK(L)->buf)); }
static int conn_getstats(lua_State *L) { return buffer_meth_getstats(L, &CONN_CHECK(L)->buf); }
static int conn_setstats(lua_State *L) { return buffer_meth_setstats(L, &CONN_CHECK(L)->buf); }
static int conn_settimeout(lua_State *L) { return timeout_meth_settimeout(L, &CONN_CHECK(L)->tm); }
static int conn_getfd(lua_State *L) { lua_pushnumber(L, CONN_CHECK(L)->sock); return 1; }
static int conn_dirty(lua_State *L) { Conn *c = CONN_CHECK(L); lua_pushboolean(L, c->state != CLOSED && (!buffer_isempty(&c->buf) || (c->old ? moc_otls_pending(c->old) != 0 : mbedtls_ssl_check_pending(&c->ssl)))); return 1; }
static int conn_want(lua_State *L) { Conn *c = CONN_CHECK(L); lua_pushstring(L, c->state == CLOSED ? "nothing" : c->err == MBEDTLS_ERR_SSL_WANT_READ ? "read" : c->err == MBEDTLS_ERR_SSL_WANT_WRITE ? "write" : "nothing"); return 1; }
static int conn_tostring(lua_State *L) { Conn *c = CONN_CHECK(L); lua_pushfstring(L, "SSL connection: %p%s", (void *)c, c->state == CLOSED ? " (closed)" : ""); return 1; }
static int closed(lua_State *L) { lua_pushnil(L); lua_pushliteral(L, "closed"); return 2; }
static int core_compression(lua_State *L) { Conn *c = CONN_CHECK(L); if (c->state != CONNECTED) return closed(L); lua_pushnil(L); return 1; }
static int core_info(lua_State *L) {
    Conn *c = CONN_CHECK(L); if (c->state == CONNECTED && c->old) { char t[256]; int b = 0, a = 0; if (!moc_otls_cipher(c->old, t, sizeof t, &b, &a)) return 0; lua_pushstring(L, t); lua_pushnumber(L, b); lua_pushnumber(L, a); lua_pushstring(L, moc_otls_version(c->old)); return 4; }
    const char *m = c->state == CONNECTED ? mbedtls_ssl_get_ciphersuite(&c->ssl) : NULL; if (!m) return 0; char n[128]; cipher_name(m, n, sizeof n);
    int v13 = mbedtls_ssl_get_version_number(&c->ssl) == MBEDTLS_SSL_VERSION_TLS1_3, bits = (int)mbedtls_ssl_ciphersuite_get_cipher_key_bitlen(mbedtls_ssl_ciphersuite_from_string(m)); const char *v = v13 ? "TLSv1.3" : "TLSv1.2", *enc = strstr(n, "CHACHA20") ? "CHACHA20/POLY1305" : strstr(n, "GCM") ? "AESGCM" : strstr(n, "CCM") ? "AESCCM" : "AES";
    const char *mac = strstr(n, "GCM") || strstr(n, "CCM") || strstr(n, "CHACHA20") ? "AEAD" : strstr(n, "SHA384") ? "SHA384" : strstr(n, "SHA256") ? "SHA256" : "SHA1";
    lua_pushfstring(L, "%s %s Kx=%s Au=%s Enc=%s(%d) Mac=%s", n, v, v13 ? "any" : strstr(n, "ECDHE-PSK") ? "ECDHEPSK" : strstr(n, "ECDHE") ? "ECDH" : strstr(n, "PSK") ? "PSK" : "RSA", v13 ? "any" : strstr(n, "ECDSA") ? "ECDSA" : strstr(n, "PSK") ? "PSK" : "RSA", enc, bits, mac);
    lua_pushnumber(L, bits); lua_pushnumber(L, bits); lua_pushstring(L, v); return 4;
}
static int core_setmethod(lua_State *L) { luaL_getmetatable(L, CONN_MT); lua_getfield(L, -1, "__index"); lua_pushvalue(L, 1); lua_pushvalue(L, 2); lua_settable(L, -3); return 0; }
static int core_copyright(lua_State *L) { lua_pushliteral(L, "LuaSec 1.3.2 - Copyright (C) 2006-2023 Bruno Silvestre, UFG"); return 1; }
static int conn_getalpn(lua_State *L) { Conn *c = CONN_CHECK(L); if (c->old) { const unsigned char *p = NULL; size_t n = moc_otls_alpn(c->old, &p); if (n) lua_pushlstring(L, (const char *)p, n); else lua_pushnil(L); return 1; } const char *s = c->alive ? mbedtls_ssl_get_alpn_protocol(&c->ssl) : NULL; lua_pushstring(L, s); return 1; }
static int sni_cb(void *p, mbedtls_ssl_context *ssl, const unsigned char *name, size_t n) {
    (void)p; Conn *c = (Conn *)(void *)((char *)ssl - offsetof(Conn, ssl));        /* several connections share one context */
    Ctx *x = ctx_named(c, ssl, (const char *)name, n); int rc = x || !c->sni_strict ? 0 : -1;
    for (int i = 0; x && i < x->npairs && !rc; i++) if (x->pairs[i]->has_crt && x->pairs[i]->has_key) rc = mbedtls_ssl_set_hs_own_cert(ssl, &x->pairs[i]->crt, &x->pairs[i]->key);
    return rc;
}
static int host_flags(lua_State *L, int from, unsigned *flags);
/* sethost(name): the name or address the peer's certificate must carry; "" takes it away. It is not sent to the peer, sni() does that. */
static int conn_sethost(lua_State *L) {
    Conn *c = CONN_CHECK(L); size_t len; const char *n = luaL_checklstring(L, 2, &len); char *own = NULL;
    if (c->state == CLOSED || !c->alive) { lua_pushnil(L); lua_pushliteral(L, "closed"); return 2; }
    if (memchr(n, 0, len)) { lua_pushnil(L); lua_pushliteral(L, "malformed hostname (embedded NUL)"); return 2; }
    if (len && !(own = strdup(n))) return luaL_error(L, "out of memory");
    free(c->host); c->host = own; lua_pushboolean(L, 1); return 1;
}
/* sethostflags(word, …): how sethost compares; every call replaces what the one before said. */
static int conn_sethostflags(lua_State *L) {
    Conn *c = CONN_CHECK(L); unsigned flags = 0; int top = lua_gettop(L);
    for (int i = 2; i <= top; i++) luaL_checkstring(L, i);
    if (c->state == CLOSED || !c->alive) { lua_pushnil(L); lua_pushliteral(L, "closed"); return 2; }
    if (!host_flags(L, 2, &flags)) return 2;
    c->host_rules = flags; lua_pushboolean(L, 1); return 1;
}
static int conn_sni(lua_State *L) {
    Conn *c = CONN_CHECK(L); if (!c->alive) return 0;
    if (c->ctx->mode == MODE_CLIENT) { const char *n = luaL_checkstring(L, 2); free(c->sni); free(c->name); c->sni = strdup(n); c->name = strdup(n); if (mbedtls_ssl_set_hostname(&c->ssl, n)) return luaL_error(L, "invalid host name"); return 0; }
    luaL_checktype(L, 2, LUA_TTABLE); c->sni_strict = lua_toboolean(L, 3); lua_pushnil(L); while (lua_next(L, 2)) { luaL_checkstring(L, -2); luaL_checkudata(L, -1, CTX_MT); lua_pop(L, 1); }
    lua_getiuservalue(L, 1, 1); lua_pushvalue(L, 2); lua_setfield(L, -2, "sni"); lua_pop(L, 1); lua_newtable(L); lua_pushnil(L); while (lua_next(L, 2)) { lua_pushvalue(L, -2); lua_insert(L, -2); lua_settable(L, -4); } lua_rawsetp(L, LUA_REGISTRYINDEX, &c->ssl);
    mbedtls_ssl_conf_sni(&c->ctx->conf, sni_cb, NULL); return 0;
}
static int conn_getsniname(lua_State *L) { lua_pushstring(L, CONN_CHECK(L)->sni); return 1; }
static int push_cert(lua_State *L, const mbedtls_x509_crt *src) {
    Cert *x = lua_newuserdatauv(L, sizeof *x, 0); mbedtls_x509_crt_init(&x->crt); x->utf8 = 0; luaL_setmetatable(L, CERT_MT); int e = mbedtls_x509_crt_parse_der(&x->crt, src->raw.p, src->raw.len); if (e) return luaL_error(L, "certificate cannot be copied"); return 1;
}
static const mbedtls_x509_crt *peer(Conn *c) { return !c->old ? mbedtls_ssl_get_peer_cert(&c->ssl) : c->peer.raw.p ? &c->peer : NULL; }
static const mbedtls_x509_crt *local(Conn *c) { for (int i = 0; i < c->ctx->npairs; i++) if (c->ctx->pairs[i]->has_crt && c->ctx->pairs[i]->has_key) return &c->ctx->pairs[i]->crt; return NULL; }
static int nth(lua_State *L, const mbedtls_x509_crt *(*get)(Conn *)) {
    Conn *c = CONN_CHECK(L); if (c->state != CONNECTED) return closed(L); lua_Integer n = luaL_optinteger(L, 2, 1); if (n < 1) { lua_pushnil(L); lua_pushliteral(L, "invalid certificate index"); return 2; }
    const mbedtls_x509_crt *x = get(c); while (x && --n) x = x->next; if (!x) { lua_pushnil(L); return 1; } return push_cert(L, x);
}
static int chain(lua_State *L, const mbedtls_x509_crt *(*get)(Conn *)) { Conn *c = CONN_CHECK(L); if (c->state != CONNECTED) return closed(L); lua_newtable(L); int i = 0; for (const mbedtls_x509_crt *x = get(c); x; x = x->next) { push_cert(L, x); lua_rawseti(L, -2, ++i); } return 1; }
static int conn_getpeercertificate(lua_State *L) { return nth(L, peer); }
static int conn_getlocalcertificate(lua_State *L) { return nth(L, local); }
static int conn_getpeerchain(lua_State *L) { return chain(L, peer); }
static int conn_getlocalchain(lua_State *L) { return chain(L, local); }
/* In the order OpenSSL finds them: the chain, what its certificates may be used for, the keys, the name, then the times. */
#define UNTRUSTED MBEDTLS_X509_BADCERT_NOT_TRUSTED
static const struct { uint32_t bit; const char *text; } VERIFY[] = {{MBEDTLS_X509_BADCERT_MISSING, "peer did not return a certificate"}, {UNTRUSTED, "unable to get local issuer certificate"}, {MBEDTLS_X509_BADCERT_OTHER, "certificate chain too long"},
    {MBEDTLS_X509_BADCERT_KEY_USAGE | MBEDTLS_X509_BADCERT_EXT_KEY_USAGE | MBEDTLS_X509_BADCERT_NS_CERT_TYPE, "unsupported certificate purpose"}, {MBEDTLS_X509_BADCERT_BAD_KEY | MBEDTLS_X509_BADCERT_BAD_PK, "EE certificate key too weak"}, {MBEDTLS_X509_BADCERT_BAD_MD, "CA md too weak"},
    {MBEDTLS_X509_BADCERT_CN_MISMATCH, "Hostname mismatch"}, {MBEDTLS_X509_BADCERT_REVOKED, "certificate revoked"}, {MBEDTLS_X509_BADCERT_EXPIRED, "certificate has expired"}, {MBEDTLS_X509_BADCERT_FUTURE, "certificate is not yet valid"}};
#define VERIFY_N (int)(sizeof VERIFY / sizeof *VERIFY)
static const char *verify_text(const Conn *c, int i, int d) {
    unsigned char ip[16]; if (VERIFY[i].bit == MBEDTLS_X509_BADCERT_CN_MISMATCH && c->host && host_ip(c->host, ip)) return "IP address mismatch";
    return VERIFY[i].bit != UNTRUSTED || !c->own[d] ? VERIFY[i].text : c->nflags == 1 ? "self signed certificate" : "self signed certificate in certificate chain";
}
static int conn_getpeerverification(lua_State *L) {
    Conn *c = CONN_CHECK(L); if (c->state != CONNECTED) { lua_pushboolean(L, 0); lua_pushliteral(L, "closed"); return 2; }
    uint32_t all = c->old ? c->verdict : mbedtls_ssl_get_verify_result(&c->ssl); if (!all) return ok(L); if (all == MBEDTLS_X509_BADCERT_SKIP_VERIFY || all == (uint32_t)-1) { lua_pushboolean(L, 0); lua_pushliteral(L, "peer certificate was not verified"); return 2; }
    lua_pushboolean(L, 0);
    if (!(c->ctx->ext & EXT_CONTINUE)) {                             /* OpenSSL stops at the first one */
        for (int i = 0; i < VERIFY_N; i++) for (int d = c->nflags - 1; d >= 0; d--) if (c->flags[d] & VERIFY[i].bit) { lua_pushstring(L, verify_text(c, i, d)); return 2; }
        for (int i = 0; i < VERIFY_N; i++) if (all & VERIFY[i].bit) { lua_pushstring(L, VERIFY[i].text); return 2; }
        lua_pushliteral(L, "certificate verify failed"); return 2;
    }
    lua_newtable(L);
    for (int d = 0; d < c->nflags; d++) {
        int k = 0, alone = c->nflags == 1 && c->flags[0] & UNTRUSTED && !c->own[0]; lua_newtable(L);
        for (int i = 0; i < VERIFY_N; i++) {
            if (alone && VERIFY[i].bit == MBEDTLS_X509_BADCERT_REVOKED) { lua_pushliteral(L, "unable to verify the first certificate"); lua_rawseti(L, -2, ++k); }
            if (c->flags[d] & VERIFY[i].bit) { lua_pushstring(L, verify_text(c, i, d)); lua_rawseti(L, -2, ++k); }
        }
        if (k) lua_rawseti(L, -2, d + 1); else lua_pop(L, 1);
    }
    return 2;
}
static int finished(lua_State *L, int other) { Conn *c = CONN_CHECK(L); if (c->state != CONNECTED) return closed(L); if (c->old) { char b[128]; size_t n = moc_otls_finished(c->old, other, b, sizeof b); if (n) lua_pushlstring(L, b, n); else lua_pushnil(L); return 1; } lua_pushnil(L); lua_pushliteral(L, "not supported"); return 2; }
static int conn_getfinished(lua_State *L) { return finished(L, 0); }
static int conn_getpeerfinished(lua_State *L) { return finished(L, 1); }
static int conn_export(lua_State *L) {
    Conn *c = CONN_CHECK(L); size_t ln, cn = 0; const char *label = luaL_checklstring(L, 2, &ln), *x = luaL_optlstring(L, 4, NULL, &cn); lua_Integer n = luaL_checkinteger(L, 3); if (c->state != CONNECTED) return closed(L); luaL_argcheck(L, n > 0 && n <= 4096, 3, "invalid length");
    unsigned char *b = lua_newuserdatauv(L, (size_t)n, 0); if (c->old ? !moc_otls_export(c->old, b, (size_t)n, label, ln, x, cn, x != NULL) : mbedtls_ssl_export_keying_material(&c->ssl, b, (size_t)n, label, ln, (const unsigned char *)x, cn, x != NULL) != 0) { lua_pushnil(L); lua_pushliteral(L, "error exporting keying material"); return 2; } lua_pushlstring(L, (char *)b, (size_t)n); return 1;
}
static int conn_nodane(lua_State *L) { CONN_CHECK(L); lua_pushboolean(L, 0); return 1; }

/* ---------- certificates ---------- */
#define CERT_CHECK(L) ((Cert *)luaL_checkudata(L, 1, CERT_MT))
static int cert_gc(lua_State *L) { mbedtls_x509_crt_free(&CERT_CHECK(L)->crt); return 0; }
static int x509_load(lua_State *L) {
    size_t n; const char *s = luaL_checklstring(L, 1, &n); Cert *x = lua_newuserdatauv(L, sizeof *x, 0); mbedtls_x509_crt_init(&x->crt); x->utf8 = 0; luaL_setmetatable(L, CERT_MT);
    int e = parse_certs(&x->crt, (const unsigned char *)s, n + 1); if (e) { char b[160]; lua_pushnil(L); lua_pushstring(L, err_text(e < 0 ? e : MBEDTLS_ERR_X509_INVALID_FORMAT, b, sizeof b)); return 2; } return 1;
}
static const char *long_name(const char *s) {
    static const char *const T[][2] = {{"CN", "commonName"}, {"C", "countryName"}, {"L", "localityName"}, {"ST", "stateOrProvinceName"}, {"O", "organizationName"}, {"OU", "organizationalUnitName"}, {"SN", "surname"}, {"GN", "givenName"}, {"serialNumber", "serialNumber"}, {"postalAddress", "postalAddress"}, {"postalCode", "postalCode"}, {"emailAddress", "emailAddress"}, {"title", "title"}, {"street", "streetAddress"}, {"DC", "domainComponent"}, {"UID", "userId"}, {NULL, NULL}};
    for (int i = 0; T[i][0]; i++) if (!strcmp(T[i][0], s)) return T[i][1];
    return s;
}
static int push_name(lua_State *L, const mbedtls_x509_name *n) {
    lua_newtable(L); int i = 0;
    for (; n; n = n->next) { if (!n->oid.p) continue; char oid[128] = ""; const char *s = NULL; mbedtls_oid_get_numeric_string(oid, sizeof oid, &n->oid); lua_newtable(L); lua_pushstring(L, oid); lua_setfield(L, -2, "oid"); lua_pushstring(L, mbedtls_oid_get_attr_short_name(&n->oid, &s) ? oid : long_name(s)); lua_setfield(L, -2, "name"); lua_pushlstring(L, (const char *)n->val.p, n->val.len); lua_setfield(L, -2, "value"); lua_rawseti(L, -2, ++i); }
    return 1;
}
static int cert_subject(lua_State *L) { return push_name(L, &CERT_CHECK(L)->crt.subject); }
static int cert_issuer(lua_State *L) { return push_name(L, &CERT_CHECK(L)->crt.issuer); }
static int push_time(lua_State *L, const mbedtls_x509_time *t) { static const char M[] = "JanFebMarAprMayJunJulAugSepOctNovDec"; char b[64]; int m = t->mon >= 1 && t->mon <= 12 ? t->mon - 1 : 0; snprintf(b, sizeof b, "%.3s %2d %02d:%02d:%02d %d GMT", M + 3 * m, t->day, t->hour, t->min, t->sec, t->year); lua_pushstring(L, b); return 1; }
static int cert_notbefore(lua_State *L) { return push_time(L, &CERT_CHECK(L)->crt.valid_from); }
static int cert_notafter(lua_State *L) { return push_time(L, &CERT_CHECK(L)->crt.valid_to); }
/* Additions of the application this port follows (observed 2026-12-25): notbefore_t, notafter_t, checkhost on certificates; sethost, sethostflags on connections. */
/* The fields of the certificate's (UTC) time read as local time, as observed: a phone at UTC+7 answered 1798204645 for "Dec 25 20:17:25 2026 GMT". */
static int push_epoch(lua_State *L, const mbedtls_x509_time *t) {
    struct tm tm; memset(&tm, 0, sizeof tm); tm.tm_year = t->year - 1900; tm.tm_mon = t->mon - 1; tm.tm_mday = t->day; tm.tm_hour = t->hour; tm.tm_min = t->min; tm.tm_sec = t->sec; tm.tm_isdst = -1;
    lua_pushinteger(L, (lua_Integer)mktime(&tm)); return 1;
}
static int cert_notbefore_t(lua_State *L) { return push_epoch(L, &CERT_CHECK(L)->crt.valid_from); }
static int cert_notafter_t(lua_State *L) { return push_epoch(L, &CERT_CHECK(L)->crt.valid_to); }
/* The option words are those of OpenSSL's X509_CHECK_FLAG_*. Returns 0 and leaves nil, message when a word is not one of them. */
static int host_flags(lua_State *L, int from, unsigned *flags) {
    static const struct { const char *name; unsigned bit; } W[] = {{"no_wildcards", HOST_NO_WILDCARDS}, {"always_check_subject", HOST_ALWAYS_SUBJECT}, {"never_check_subject", HOST_NEVER_SUBJECT}, {"no_partial_wildcards", HOST_NO_PARTIAL}, {"multi_label_wildcards", HOST_MULTI_LABEL}, {"single_label_subdomains", HOST_SINGLE_LABEL}};
    int top = lua_gettop(L); *flags = 0;
    for (int i = from; i <= top; i++) luaL_checkstring(L, i);
    for (int i = from; i <= top; i++) {
        const char *w = lua_tostring(L, i); size_t k = 0;
        for (; k < sizeof W / sizeof *W; k++) if (!strcmp(W[k].name, w)) { *flags |= W[k].bit; break; }
        if (k == sizeof W / sizeof *W) { lua_pushnil(L); lua_pushfstring(L, "invalid checkhost option (%s)", w); return 0; }
    }
    return 1;
}
static int cert_checkhost(lua_State *L) {
    Cert *x = CERT_CHECK(L); size_t m = 0; const char *host = luaL_checklstring(L, 2, &m); unsigned flags = 0;
    if (!host_flags(L, 3, &flags)) return 2;
    if (m > 1 && !host[m - 1]) m--;                                  /* one NUL at the end is forgiven, by checkhost only */
    if (memchr(host, 0, m)) { lua_pushnil(L); lua_pushliteral(L, "error checking hostname (malformed name)"); return 2; }
    lua_pushboolean(L, cert_named(&x->crt, host, m, flags)); return 1;
}
static int64_t seconds_of(const mbedtls_x509_time *t) { int64_t y = t->year, m = t->mon; y -= m <= 2; int64_t era = (y >= 0 ? y : y - 399) / 400, yoe = y - era * 400, doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + t->day - 1, doe = yoe * 365 + yoe / 4 - yoe / 100 + doy; return (era * 146097 + doe - 719468) * 86400 + t->hour * 3600 + t->min * 60 + t->sec; }
static int cert_validat(lua_State *L) { Cert *x = CERT_CHECK(L); lua_Integer t = (lua_Integer)luaL_checknumber(L, 2); lua_pushboolean(L, seconds_of(&x->crt.valid_from) <= t && t <= seconds_of(&x->crt.valid_to)); return 1; }
static int cert_serial(lua_State *L) { const mbedtls_x509_buf *s = &CERT_CHECK(L)->crt.serial; luaL_Buffer b; luaL_buffinit(L, &b); size_t i = 0; while (i + 1 < s->len && !s->p[i]) i++; for (; i < s->len; i++) { char h[3]; snprintf(h, sizeof h, "%02X", s->p[i]); luaL_addstring(&b, h); } luaL_pushresult(&b); return 1; }
static int cert_digest(lua_State *L) {
    Cert *x = CERT_CHECK(L); const char *a = luaL_optstring(L, 2, "sha1"); char up[16]; size_t i = 0; for (; a[i] && i < sizeof up - 1; i++) up[i] = (char)(a[i] >= 'a' && a[i] <= 'z' ? a[i] - 32 : a[i]); up[i] = 0;
    const mbedtls_md_info_t *m = mbedtls_md_info_from_string(up); unsigned char d[MBEDTLS_MD_MAX_SIZE]; if (!m || mbedtls_md(m, x->crt.raw.p, x->crt.raw.len, d)) { lua_pushnil(L); lua_pushfstring(L, "digest algorithm not supported (%s)", a); return 2; }
    char h[2 * MBEDTLS_MD_MAX_SIZE + 1]; for (i = 0; i < mbedtls_md_get_size(m); i++) snprintf(h + 2 * i, 3, "%02x", d[i]); lua_pushstring(L, h); return 1;
}
static int push_pem(lua_State *L, const char *kind, const unsigned char *der, size_t n) { char h[64], f[64]; snprintf(h, sizeof h, "-----BEGIN %s-----\n", kind); snprintf(f, sizeof f, "-----END %s-----\n", kind); size_t cap = n * 2 + 256, got; unsigned char *b = lua_newuserdatauv(L, cap, 0); if (mbedtls_pem_write_buffer(h, f, der, n, b, cap, &got)) { lua_pushnil(L); return 1; } lua_pushstring(L, (char *)b); return 1; }
static int cert_pem(lua_State *L) { Cert *x = CERT_CHECK(L); return push_pem(L, "CERTIFICATE", x->crt.raw.p, x->crt.raw.len); }
static int cert_pubkey(lua_State *L) { Cert *x = CERT_CHECK(L); push_pem(L, "PUBLIC KEY", x->crt.pk_raw.p, x->crt.pk_raw.len); lua_pushstring(L, mbedtls_pk_can_do(&x->crt.pk, MBEDTLS_PK_RSA) ? "RSA" : mbedtls_pk_can_do(&x->crt.pk, MBEDTLS_PK_ECKEY) ? "EC" : "Unknown"); lua_pushinteger(L, (lua_Integer)mbedtls_pk_get_bitlen(&x->crt.pk)); return 3; }
static int cert_signame(lua_State *L) { static const struct { const char *o, *n; } T[] = {{MBEDTLS_OID_PKCS1_SHA1, "RSA-SHA1"}, {MBEDTLS_OID_PKCS1_SHA256, "RSA-SHA256"}, {MBEDTLS_OID_PKCS1_SHA384, "RSA-SHA384"}, {MBEDTLS_OID_PKCS1_SHA512, "RSA-SHA512"}, {MBEDTLS_OID_ECDSA_SHA256, "ecdsa-with-SHA256"}, {MBEDTLS_OID_ECDSA_SHA384, "ecdsa-with-SHA384"}, {MBEDTLS_OID_ECDSA_SHA512, "ecdsa-with-SHA512"}, {MBEDTLS_OID_RSASSA_PSS, "RSASSA-PSS"}};
    const mbedtls_x509_buf *o = &CERT_CHECK(L)->crt.sig_oid; for (size_t i = 0; i < sizeof T / sizeof *T; i++) if (strlen(T[i].o) == o->len && !memcmp(T[i].o, o->p, o->len)) { lua_pushstring(L, T[i].n); return 1; } lua_pushnil(L); return 1; }
static int cert_setencode(lua_State *L) { Cert *x = CERT_CHECK(L); const char *e = luaL_checkstring(L, 2); int u = !strcmp(e, "utf8"); if (!u && strcmp(e, "ai5")) { lua_pushboolean(L, 0); return 1; } x->utf8 = u; return ok(L); }
static void add_san(lua_State *L, const char *k, const char *p, size_t n) { if (lua_getfield(L, -1, k) != LUA_TTABLE) { lua_pop(L, 1); lua_newtable(L); lua_pushvalue(L, -1); lua_setfield(L, -3, k); } lua_pushlstring(L, p, n); lua_rawseti(L, -2, (lua_Integer)lua_rawlen(L, -2) + 1); lua_pop(L, 1); }
static int cert_extensions(lua_State *L) {
    Cert *x = CERT_CHECK(L); lua_newtable(L); if (!mbedtls_x509_crt_has_ext_type(&x->crt, MBEDTLS_X509_EXT_SUBJECT_ALT_NAME)) return 1; lua_newtable(L); lua_pushliteral(L, "X509v3 Subject Alternative Name"); lua_setfield(L, -2, "name");
    for (const mbedtls_x509_sequence *s = &x->crt.subject_alt_names; s; s = s->next) { int t = s->buf.tag & 0x1F; const char *p = (const char *)s->buf.p; size_t n = s->buf.len; if (t == 2) add_san(L, "dNSName", p, n); else if (t == 1) add_san(L, "rfc822Name", p, n); else if (t == 6) add_san(L, "uniformResourceIdentifier", p, n); else if (t == 7 && (n == 4 || n == 16)) { char b[INET6_ADDRSTRLEN]; if (inet_ntop(n == 4 ? AF_INET : AF_INET6, p, b, sizeof b)) add_san(L, "iPAddress", b, strlen(b)); } }
    lua_setfield(L, -2, "2.5.29.17"); return 1;
}
static int cert_issued(lua_State *L) {                                            /* root:issued(certificate, [intermediate …]) */
    Cert *root = CERT_CHECK(L), *leaf = luaL_checkudata(L, 2, CERT_MT); int top = lua_gettop(L); mbedtls_x509_crt c; mbedtls_x509_crt_init(&c); int e = mbedtls_x509_crt_parse_der(&c, leaf->crt.raw.p, leaf->crt.raw.len);
    for (int i = 3; i <= top && !e; i++) { Cert *m = luaL_testudata(L, i, CERT_MT); if (!m) { mbedtls_x509_crt_free(&c); return luaL_argerror(L, i, "certificate expected"); } e = mbedtls_x509_crt_parse_der(&c, m->crt.raw.p, m->crt.raw.len); }
    uint32_t f = 0; if (!e) e = mbedtls_x509_crt_verify(&c, &root->crt, NULL, NULL, &f, NULL, NULL); mbedtls_x509_crt_free(&c); if (!e) return ok(L);
    lua_pushboolean(L, 0); for (size_t i = 0; i < sizeof VERIFY / sizeof *VERIFY; i++) if (f & VERIFY[i].bit) { lua_pushstring(L, VERIFY[i].text); return 2; } lua_pushliteral(L, "certificate verify failed"); return 2;
}
static int cert_tostring(lua_State *L) { lua_pushfstring(L, "X509 certificate: %p", (void *)CERT_CHECK(L)); return 1; }

/* ---------- modules ---------- */
static void klass(lua_State *L, const char *mt, const luaL_Reg *methods, const luaL_Reg *meta) { if (luaL_newmetatable(L, mt)) { luaL_setfuncs(L, meta, 0); lua_newtable(L); luaL_setfuncs(L, methods, 0); lua_setfield(L, -2, "__index"); } lua_pop(L, 1); }
int luaopen_ssl_context(lua_State *L) {
    static const luaL_Reg f[] = {{"create", ctx_create}, {"locations", ctx_locations}, {"loadcert", ctx_loadcert}, {"loadkey", ctx_loadkey}, {"checkkey", ctx_checkkey}, {"setalpn", ctx_setalpn}, {"setalpncb", ctx_setalpncb}, {"setcipher", ctx_setcipher}, {"setciphersuites", ctx_setciphersuites}, {"setdepth", ctx_setdepth}, {"setdhparam", ctx_setdhparam}, {"setverify", ctx_setverify}, {"setoptions", ctx_setoptions},
        {"setpskhint", ctx_setpskhint}, {"setserverpskcb", ctx_setserverpskcb}, {"setclientpskcb", ctx_setclientpskcb}, {"setmode", ctx_setmode}, {"setcurve", ctx_setcurveslist}, {"setcurveslist", ctx_setcurveslist}, {"setdane", ctx_setdane}, {NULL, NULL}}, methods[] = {{"setverifyext", ctx_setverifyext}, {NULL, NULL}}, meta[] = {{"__gc", ctx_gc}, {"__close", ctx_gc}, {"__tostring", ctx_tostring}, {NULL, NULL}};
    klass(L, CTX_MT, methods, meta); luaL_newlib(L, f); return 1;
}
int luaopen_ssl_core(lua_State *L) {
    static const luaL_Reg f[] = {{"compression", core_compression}, {"create", core_create}, {"info", core_info}, {"setfd", core_setfd}, {"setmethod", core_setmethod}, {"copyright", core_copyright}, {NULL, NULL}}, meta[] = {{"__gc", conn_close}, {"__close", conn_close}, {"__tostring", conn_tostring}, {NULL, NULL}},
        methods[] = {{"close", conn_close}, {"getalpn", conn_getalpn}, {"getfd", conn_getfd}, {"getfinished", conn_getfinished}, {"getpeercertificate", conn_getpeercertificate}, {"getlocalcertificate", conn_getlocalcertificate}, {"getpeerchain", conn_getpeerchain}, {"getlocalchain", conn_getlocalchain}, {"getpeerverification", conn_getpeerverification}, {"getpeerfinished", conn_getpeerfinished},
            {"exportkeyingmaterial", conn_export}, {"getsniname", conn_getsniname}, {"getstats", conn_getstats}, {"setstats", conn_setstats}, {"dirty", conn_dirty}, {"dohandshake", conn_handshake}, {"receive", conn_receive}, {"send", conn_send}, {"settimeout", conn_settimeout}, {"sni", conn_sni}, {"sethost", conn_sethost}, {"sethostflags", conn_sethostflags}, {"want", conn_want}, {"setdane", conn_nodane}, {"settlsa", conn_nodane}, {NULL, NULL}};
    socket_open(); klass(L, CONN_MT, methods, meta); luaL_newlib(L, f); lua_pushinteger(L, SOCKET_INVALID); lua_setfield(L, -2, "SOCKET_INVALID"); return 1;
}
int luaopen_ssl_x509(lua_State *L) {
    static const luaL_Reg f[] = {{"load", x509_load}, {NULL, NULL}}, meta[] = {{"__gc", cert_gc}, {"__close", cert_gc}, {"__tostring", cert_tostring}, {NULL, NULL}}, methods[] = {{"digest", cert_digest}, {"setencode", cert_setencode}, {"extensions", cert_extensions}, {"getsignaturename", cert_signame}, {"issuer", cert_issuer}, {"notbefore", cert_notbefore}, {"notafter", cert_notafter}, {"notbefore_t", cert_notbefore_t}, {"notafter_t", cert_notafter_t}, {"checkhost", cert_checkhost}, {"issued", cert_issued},
        {"pem", cert_pem}, {"pubkey", cert_pubkey}, {"serial", cert_serial}, {"subject", cert_subject}, {"validat", cert_validat}, {NULL, NULL}};
    klass(L, CERT_MT, methods, meta); luaL_newlib(L, f); return 1;
}
/* Every name the original lists; false = this library cannot do it. */
int luaopen_ssl_config(lua_State *L) {
    static const char *const curves[] = {"Oakley-EC2N-3", "Oakley-EC2N-4", "P-256", "P-384", "P-521", "SM2", "X25519", "X448", "brainpoolP160r1", "brainpoolP160t1", "brainpoolP192r1", "brainpoolP192t1", "brainpoolP224r1", "brainpoolP224t1", "brainpoolP256r1", "brainpoolP256t1", "brainpoolP320r1", "brainpoolP320t1", "brainpoolP384r1", "brainpoolP384t1", "brainpoolP512r1", "brainpoolP512t1", "c2pnb163v1", "c2pnb163v2", "c2pnb163v3", "c2pnb176v1", "c2pnb208w1", "c2pnb272w1", "c2pnb304w1",
        "c2pnb368w1", "c2tnb191v1", "c2tnb191v2", "c2tnb191v3", "c2tnb239v1", "c2tnb239v2", "c2tnb239v3", "c2tnb359v1", "c2tnb431r1", "prime192v1", "prime192v2", "prime192v3", "prime239v1", "prime239v2", "prime239v3", "prime256v1", "secp112r1", "secp112r2", "secp128r1", "secp128r2", "secp160k1", "secp160r1", "secp160r2", "secp192k1", "secp224k1", "secp224r1", "secp256k1", "secp384r1", "secp521r1", "sect113r1", "sect113r2", "sect131r1", "sect131r2", "sect163k1", "sect163r1", "sect163r2", "sect193r1",
        "sect193r2", "sect233k1", "sect233r1", "sect239k1", "sect283k1", "sect283r1", "sect409k1", "sect409r1", "sect571k1", "sect571r1", "wap-wsg-idm-ecid-wtls1", "wap-wsg-idm-ecid-wtls10", "wap-wsg-idm-ecid-wtls11", "wap-wsg-idm-ecid-wtls12", "wap-wsg-idm-ecid-wtls3", "wap-wsg-idm-ecid-wtls4", "wap-wsg-idm-ecid-wtls5", "wap-wsg-idm-ecid-wtls6", "wap-wsg-idm-ecid-wtls7", "wap-wsg-idm-ecid-wtls8", "wap-wsg-idm-ecid-wtls9", NULL};
#define FLAG(n, v) (lua_pushboolean(L, v), lua_setfield(L, -2, n))
    lua_newtable(L); lua_newtable(L); FLAG("tlsv1", MOC_OTLS); FLAG("tlsv1_1", MOC_OTLS); FLAG("tlsv1_2", 1); FLAG("tlsv1_3", 1); lua_setfield(L, -2, "protocols");
    lua_newtable(L); for (int i = 0; OPTIONS[i]; i++) FLAG(OPTIONS[i], 1); lua_setfield(L, -2, "options"); lua_newtable(L); FLAG("ec", 1); lua_setfield(L, -2, "algorithms"); lua_newtable(L); for (int i = 0; curves[i]; i++) FLAG(curves[i], group_id(curves[i], strlen(curves[i])) != 0 || (MOC_OTLS && moc_otls_knows_curve(curves[i]))); lua_setfield(L, -2, "curves");
    lua_newtable(L); FLAG("alpn", 1); FLAG("psk", 1); FLAG("curves_list", 1); FLAG("ecdh_auto", 1); lua_newtable(L); FLAG("no_ee_namechecks", 0); lua_setfield(L, -2, "dane"); lua_setfield(L, -2, "capabilities"); return 1;
}
