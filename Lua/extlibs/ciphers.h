/* ciphers.c: block ciphers, stream ciphers and digests of openssl.lua that the system does not offer. */
#ifndef MOC_CIPHERS_H
#define MOC_CIPHERS_H
#include <stddef.h>
#include <stdint.h>
enum { MOC_AES, MOC_DES, MOC_DES2, MOC_DES3, MOC_SM4, MOC_RC4, MOC_CHACHA20 };
typedef union { uint64_t d[48]; uint32_t w[32]; } MocSchedule;
typedef struct { uint32_t w[16]; unsigned i, j; unsigned char s[256]; } MocStream;
void moc_block_key(int alg, const unsigned char *key, MocSchedule *s);                                                    /* DES 8, DES2 and SM4 16, DES3 24 bytes */
void moc_block(int alg, const MocSchedule *s, int enc, const unsigned char *in, size_t n, unsigned char *out);           /* whole blocks; in == out allowed */
void moc_stream_key(int alg, const unsigned char *key, size_t klen, const unsigned char *iv, MocStream *s);              /* ChaCha20: 32 byte key, 16 byte iv */
void moc_stream(int alg, MocStream *s, const unsigned char *in, size_t n, unsigned char *out);
void moc_md4_block(uint32_t *s, const unsigned char *p);
void moc_rmd160_block(uint32_t *s, const unsigned char *p);
void moc_sm3_block(uint32_t *s, const unsigned char *p);
void moc_keccak(uint64_t *a);
#endif
