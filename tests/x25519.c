/* X25519 of mbedTLS as the app uses it: RFC 7748, then a fixed row of keys and points. tests/x25519.sh builds this twice, with the code of Project Everest and with the general code of ecp.c: every line must be the same. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "mbedtls/ecp.h"
#include "psa/crypto.h"
static unsigned long long s = 88172645463325252ull; static unsigned char rnd(void) { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return (unsigned char)(s >> 24); }
static int rng(void *p, unsigned char *b, size_t n) { (void)p; static unsigned x = 1; while (n--) { x = x * 1103515245u + 12345u; *b++ = (unsigned char)(x >> 16); } return 0; }
static void hex(const char *t, unsigned char *b) { for (int i = 0; i < 32; i++) { unsigned v; sscanf(t + 2 * i, "%2x", &v); b[i] = (unsigned char)v; } }
static mbedtls_ecp_group g;
static int mul(unsigned char out[32], const unsigned char k[32], const unsigned char *u, int same) {      /* as ecdh: key and point read in their usual form; u = NULL: the base point */
    mbedtls_mpi m; mbedtls_ecp_point P, R; unsigned char c[32]; size_t n = 0; memcpy(c, k, 32); c[0] &= 248; c[31] = (unsigned char)((c[31] & 127) | 64); mbedtls_mpi_init(&m); mbedtls_ecp_point_init(&P); mbedtls_ecp_point_init(&R); memset(out, 0, 32);
    int e = mbedtls_mpi_read_binary_le(&m, c, 32); if (!e) e = u ? mbedtls_ecp_point_read_binary(&g, &P, u, 32) : mbedtls_ecp_copy(&P, &g.G); mbedtls_ecp_point *to = same ? &P : &R;
    if (!e) e = mbedtls_ecp_mul(&g, to, &m, &P, rng, NULL); if (!e && (mbedtls_mpi_cmp_int(&to->MBEDTLS_PRIVATE(Z), 1) || to->MBEDTLS_PRIVATE(Y).MBEDTLS_PRIVATE(p))) e = 77; if (!e) e = mbedtls_ecp_point_write_binary(&g, to, MBEDTLS_ECP_PF_UNCOMPRESSED, &n, out, 32);
    mbedtls_mpi_free(&m); mbedtls_ecp_point_free(&P); mbedtls_ecp_point_free(&R); return e;
}
static void line(const char *what, int e, const unsigned char *b) { printf("%s %d ", what, e); for (int i = 0; i < 32; i++) printf("%02x", b[i]); puts(""); }
#define WANT(t) do { unsigned char w_[32]; hex(t, w_); if (e || memcmp(w_, o, 32)) { printf("FAIL line %d\n", __LINE__); return 1; } } while (0)
int main(int argc, char **argv) {
    unsigned char k[32], u[32], o[32]; int e; mbedtls_ecp_group_init(&g); if (psa_crypto_init() != PSA_SUCCESS || mbedtls_ecp_group_load(&g, MBEDTLS_ECP_DP_CURVE25519)) return 2;
    if (argc > 1) { memset(k, 9, 32); clock_t t = clock(); int n = atoi(argv[1]); for (int i = 0; i < n; i++) { mul(o, k, NULL, 0); memcpy(k, o, 32); } fprintf(stderr, "%s: %.3f ms for one multiplication\n", argv[0], (double)(clock() - t) * 1000 / CLOCKS_PER_SEC / n); return 0; }
    hex("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", k); hex("e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c", u); e = mul(o, k, u, 0); WANT("c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552");
    hex("4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d", k); hex("e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493", u); e = mul(o, k, u, 1); WANT("95cbde9476e8907d7aade45cb4b873f88b595a68799fa152e6f8f7647aac7957");
    hex("77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a", k); e = mul(o, k, NULL, 0); WANT("8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a");
    memset(k, 0, 32); memset(u, 0, 32); k[0] = u[0] = 9; for (int i = 1; i <= 1000; i++) { e = mul(o, k, u, i & 1); if (e) return 3; memcpy(u, k, 32); memcpy(k, o, 32); if (i == 1) WANT("422c8e7a6227d7bca1350b3e2bb7279f7897b87bb6854b783c60e80311ae3079"); } WANT("684cf59ba83309552800ef566f2f4d3c1c3887c49360e3875f2eb94d99532c51");
    /* points of small order, zero, p and its neighbours, numbers from p to 2^255 - 1, the top bit set */
    static const char *const odd[] = {"0000000000000000000000000000000000000000000000000000000000000000", "0100000000000000000000000000000000000000000000000000000000000000", "0200000000000000000000000000000000000000000000000000000000000000", "e0eb7a7c3b41b8ae1656e3faf19fc46ada098deb9c32b1fd866205165f49b800",
        "5f9c95bca3508c24b1d0b1559c83ef5b04445cc4581c8e86d8224eddd09f1157", "ecffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f", "edffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f", "eeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f", "efffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f",
        "f6ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f", "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f", "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff", "0900000000000000000000000000000000000000000000000000000000000080", "ebffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f"};
    for (size_t i = 0; i < sizeof odd / sizeof *odd; i++) for (int j = 0; j < 4; j++) { for (int n = 0; n < 32; n++) k[n] = j == 0 ? 0 : j == 1 ? 255 : rnd(); hex(odd[i], u); e = mul(o, k, u, j & 1); line("odd", e, o); }
    for (int i = 0; i < 3000; i++) { for (int n = 0; n < 32; n++) { k[n] = rnd(); u[n] = rnd(); } if (i % 7 == 0) memset(u + 8, 255, 24); if (i % 11 == 0) memset(u + 3, 0, 29); if (i % 13 == 0) memset(k + 1, 0, 30); e = mul(o, k, i % 5 ? u : NULL, i & 1); line("row", e, o); }
    puts("END"); return 0;
}
