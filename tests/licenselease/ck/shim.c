#define OPENSSL_SUPPRESS_DEPRECATED
#include "shim.h"
#include <openssl/ecdsa.h>
#include <openssl/evp.h>
#include <openssl/sha.h>
void ck_sha256(const unsigned char *d, size_t n, unsigned char out[32]) { SHA256(d, n, out); }
int ck_ed_verify(const unsigned char pub[32], const unsigned char *sig, const unsigned char *d, size_t n) {
    EVP_PKEY *k = EVP_PKEY_new_raw_public_key(EVP_PKEY_ED25519, NULL, pub, 32); EVP_MD_CTX *c = EVP_MD_CTX_new();
    int ok = k && EVP_DigestVerifyInit(c, NULL, NULL, NULL, k) == 1 && EVP_DigestVerify(c, sig, 64, d, n) == 1;
    EVP_MD_CTX_free(c); EVP_PKEY_free(k); return ok;
}
int ck_ed_sign(const unsigned char priv[32], const unsigned char *d, size_t n, unsigned char sig[64]) {
    EVP_PKEY *k = EVP_PKEY_new_raw_private_key(EVP_PKEY_ED25519, NULL, priv, 32); EVP_MD_CTX *c = EVP_MD_CTX_new(); size_t len = 64;
    int ok = k && EVP_DigestSignInit(c, NULL, NULL, NULL, k) == 1 && EVP_DigestSign(c, sig, &len, d, n) == 1;
    EVP_MD_CTX_free(c); EVP_PKEY_free(k); return ok;
}
int ck_ed_public(const unsigned char priv[32], unsigned char pub[32]) {
    EVP_PKEY *k = EVP_PKEY_new_raw_private_key(EVP_PKEY_ED25519, NULL, priv, 32); size_t len = 32;
    int ok = k && EVP_PKEY_get_raw_public_key(k, pub, &len) == 1; EVP_PKEY_free(k); return ok;
}
static EC_KEY *key_of(const unsigned char priv[32]) {
    EC_KEY *k = EC_KEY_new_by_curve_name(NID_X9_62_prime256v1); const EC_GROUP *g = EC_KEY_get0_group(k);
    BIGNUM *b = BN_bin2bn(priv, 32, NULL); EC_POINT *p = EC_POINT_new(g);
    int ok = EC_KEY_set_private_key(k, b) && EC_POINT_mul(g, p, b, NULL, NULL, NULL) && EC_KEY_set_public_key(k, p) && EC_KEY_check_key(k);
    BN_free(b); EC_POINT_free(p); if (!ok) { EC_KEY_free(k); k = NULL; } return k;
}
int ck_ec_public(const unsigned char priv[32], unsigned char pub[65]) {
    EC_KEY *k = key_of(priv); if (!k) return 0;
    size_t n = EC_POINT_point2oct(EC_KEY_get0_group(k), EC_KEY_get0_public_key(k), POINT_CONVERSION_UNCOMPRESSED, pub, 65, NULL); EC_KEY_free(k); return n == 65;
}
int ck_ec_sign(const unsigned char priv[32], const unsigned char *d, size_t n, unsigned char sig[64]) {
    unsigned char h[32]; SHA256(d, n, h); EC_KEY *k = key_of(priv); if (!k) return 0;
    ECDSA_SIG *s = ECDSA_do_sign(h, 32, k); int ok = s && BN_bn2binpad(ECDSA_SIG_get0_r(s), sig, 32) == 32 && BN_bn2binpad(ECDSA_SIG_get0_s(s), sig + 32, 32) == 32;
    ECDSA_SIG_free(s); EC_KEY_free(k); return ok;
}
int ck_ec_new(unsigned char priv[32]) {
    EC_KEY *k = EC_KEY_new_by_curve_name(NID_X9_62_prime256v1); int ok = EC_KEY_generate_key(k) && BN_bn2binpad(EC_KEY_get0_private_key(k), priv, 32) == 32; EC_KEY_free(k); return ok;
}
