/* Lua/tlsflight.h under a bad line: both ends of a handshake in memory, every send takes a random part of what it is given or says "not now", reads too. tests/tlsflight.sh builds and runs it. */
#include <stdio.h>
#include <mbedtls/ssl.h>
#include <mbedtls/entropy.h>
#include <mbedtls/ctr_drbg.h>
#include <mbedtls/x509_crt.h>
#include <mbedtls/pk.h>
#include <psa/crypto.h>
#include "tlsflight.h"
typedef struct { unsigned char b[1 << 17]; size_t at, n; } Pipe;
typedef struct { Pipe *out, *in; moc_flight flight; mbedtls_ssl_context ssl; int sends, bad; } End;
static unsigned seed; static unsigned rnd(unsigned n) { seed = seed * 1103515245u + 12345u; return (seed >> 16) % n; }
static int put(void *p, const unsigned char *b, size_t n) {
    End *e = p; if (e->bad && rnd(3) == 0) return MBEDTLS_ERR_SSL_WANT_WRITE; if (e->bad && n > 1) n = 1 + rnd((unsigned)n);
    if (e->out->n + n > sizeof e->out->b) return -1; memcpy(e->out->b + e->out->n, b, n); e->out->n += n; e->sends++; return (int)n;
}
static int bio_send(void *p, const unsigned char *b, size_t n) { return moc_flight_send(&((End *)p)->flight, p, put, b, n); }
static int bio_recv(void *p, unsigned char *b, size_t n) {
    End *e = p; int f = moc_flight_flush(&e->flight, e, put); if (f) return f; size_t k = e->in->n - e->in->at; if (!k || (e->bad && rnd(4) == 0)) return MBEDTLS_ERR_SSL_WANT_READ;
    if (k > n) k = n; if (e->bad && k > 1) k = 1 + rnd((unsigned)k); memcpy(b, e->in->b + e->in->at, k); e->in->at += k; return (int)k;
}
static int again(int e) { return e == MBEDTLS_ERR_SSL_WANT_READ || e == MBEDTLS_ERR_SSL_WANT_WRITE || e == MBEDTLS_ERR_SSL_RECEIVED_NEW_SESSION_TICKET; }
static mbedtls_entropy_context entropy; static mbedtls_ctr_drbg_context rng; static mbedtls_pk_context key; static mbedtls_x509_crt crt;
#define CHECK(x) do { if (!(x)) { printf("FAIL line %d: %s (seed %u)\n", __LINE__, #x, start); exit(1); } } while (0)
static int once(unsigned start, int version, int bad, int mutual, int *sends) {
    static Pipe a, b; memset(&a, 0, sizeof a); memset(&b, 0, sizeof b); seed = start; End c = {.out = &a, .in = &b, .bad = bad}, s = {.out = &b, .in = &a, .bad = bad}; mbedtls_ssl_config f[2]; End *e[2] = {&c, &s}; int done[2] = {0, 0};
    for (int i = 0; i < 2; i++) {
        mbedtls_ssl_init(&e[i]->ssl); mbedtls_ssl_config_init(&f[i]); CHECK(!mbedtls_ssl_config_defaults(&f[i], i, MBEDTLS_SSL_TRANSPORT_STREAM, MBEDTLS_SSL_PRESET_DEFAULT)); mbedtls_ssl_conf_rng(&f[i], mbedtls_ctr_drbg_random, &rng);
        mbedtls_ssl_conf_min_tls_version(&f[i], version); mbedtls_ssl_conf_max_tls_version(&f[i], version); mbedtls_ssl_conf_authmode(&f[i], i && !mutual ? MBEDTLS_SSL_VERIFY_NONE : MBEDTLS_SSL_VERIFY_REQUIRED);
        mbedtls_ssl_conf_ca_chain(&f[i], &crt, NULL); CHECK(!mbedtls_ssl_conf_own_cert(&f[i], &crt, &key)); CHECK(!mbedtls_ssl_setup(&e[i]->ssl, &f[i])); mbedtls_ssl_set_bio(&e[i]->ssl, e[i], bio_send, bio_recv, NULL);
    }
    CHECK(!mbedtls_ssl_set_hostname(&c.ssl, "localhost"));
    for (int n = 0; !(done[0] && done[1]); n++) { CHECK(n < 20000); for (int i = 0; i < 2; i++) if (!done[i]) { int r = moc_flight_handshake(&e[i]->flight, &e[i]->ssl, e[i], put); CHECK(!r || again(r)); CHECK(r == MBEDTLS_ERR_SSL_WANT_WRITE || !e[i]->flight.n); if (!r) { CHECK(!e[i]->flight.b); done[i] = 1; } } }
    *sends = c.sends; CHECK(!strcmp(mbedtls_ssl_get_version(&c.ssl), version == MBEDTLS_SSL_VERSION_TLS1_3 ? "TLSv1.3" : "TLSv1.2"));
    static unsigned char t[3000], u[3000]; for (int i = 0; i < 3000; i++) t[i] = (unsigned char)rnd(256);
    for (int i = 0; i < 2; i++) { size_t w = 0, g = 0; for (int n = 0; g < sizeof t; n++) { CHECK(n < 20000); int r = w < sizeof t ? mbedtls_ssl_write(&e[i]->ssl, t + w, sizeof t - w) : 0; if (r > 0) w += (size_t)r; else CHECK(!r || again(r)); r = mbedtls_ssl_read(&e[!i]->ssl, u + g, sizeof u - g); if (r > 0) g += (size_t)r; else CHECK(again(r)); } CHECK(!memcmp(t, u, sizeof t)); }
    for (int i = 0; i < 2; i++) { moc_flight_drop(&e[i]->flight); mbedtls_ssl_free(&e[i]->ssl); mbedtls_ssl_config_free(&f[i]); } return 1;
}
static size_t slurp(const char *path, unsigned char *b, size_t cap) { FILE *f = fopen(path, "rb"); size_t n = f ? fread(b, 1, cap - 1, f) : 0; if (f) fclose(f); b[n] = 0; return n ? n + 1 : 0; }
int main(int argc, char **argv) {                                                 /* certificate, key */
    unsigned start = 0; static unsigned char t[8192]; size_t n; mbedtls_entropy_init(&entropy); mbedtls_ctr_drbg_init(&rng); mbedtls_pk_init(&key); mbedtls_x509_crt_init(&crt); CHECK(argc == 3);
    CHECK(psa_crypto_init() == PSA_SUCCESS); CHECK(!mbedtls_ctr_drbg_seed(&rng, mbedtls_entropy_func, &entropy, NULL, 0));
    CHECK((n = slurp(argv[1], t, sizeof t))); CHECK(!mbedtls_x509_crt_parse(&crt, t, n)); CHECK((n = slurp(argv[2], t, sizeof t))); CHECK(!mbedtls_pk_parse_key(&key, t, n, NULL, 0, mbedtls_ctr_drbg_random, &rng));
    for (int v = 0; v < 2; v++) for (int m = 0; m < 2; m++) {
        int version = v ? MBEDTLS_SSL_VERSION_TLS1_3 : MBEDTLS_SSL_VERSION_TLS1_2, sends = 0; once(1, version, 0, m, &sends); if (sends != 2) { printf("FAIL: %d sends of the client, expected 2 (1.%d, mutual %d)\n", sends, v + 2, m); return 1; }
        for (start = 1; start <= 150; start++) once(start, version, 1, m, &sends);
    }
    mbedtls_x509_crt_free(&crt); mbedtls_pk_free(&key); mbedtls_ctr_drbg_free(&rng); mbedtls_entropy_free(&entropy); mbedtls_psa_crypto_free(); puts("TLSFLIGHT OK"); return 0;
}
