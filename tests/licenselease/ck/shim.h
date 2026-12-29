// The few operations of CryptoKit that the licence uses, by OpenSSL. All buffers: raw keys and signatures.
#include <stddef.h>
void ck_sha256(const unsigned char *d, size_t n, unsigned char out[32]);
int ck_ed_verify(const unsigned char pub[32], const unsigned char *sig, const unsigned char *d, size_t n);
int ck_ed_sign(const unsigned char priv[32], const unsigned char *d, size_t n, unsigned char sig[64]);
int ck_ed_public(const unsigned char priv[32], unsigned char pub[32]);
int ck_ec_public(const unsigned char priv[32], unsigned char pub[65]);
int ck_ec_sign(const unsigned char priv[32], const unsigned char *d, size_t n, unsigned char sig[64]);
int ck_ec_new(unsigned char priv[32]);
