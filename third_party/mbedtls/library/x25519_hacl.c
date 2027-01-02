/* X25519 by the verified C code of Project Everest (HACL*, Apache-2.0) that Mbed TLS carries in 3rdparty/everest, for ecp_mul_mxz() in ecp.c: the same numbers as the general code there, many times faster. Most of the
   processor time of a TLS handshake was spent there. Constant time. Needs 128-bit integers; without them, or with MOC_GENERIC_X25519, ecp.c uses its own code. The small functions below stand for the headers of KreMLin. */
#include "common.h"
#include "x25519_hacl.h"
#if defined(MOC_X25519_HACL)
#include <stdint.h>
#include <string.h>
#include "mbedtls/platform_util.h"
typedef unsigned __int128 uint128_t;
#define KRML_CHECK_SIZE(size, n) ((void) 0)
static inline uint64_t load64_le(const uint8_t *b) { uint64_t x = 0; for (int i = 7; i >= 0; i--) x = x << 8 | b[i]; return x; }
static inline void store64_le(uint8_t *b, uint64_t x) { for (int i = 0; i < 8; i++) b[i] = (uint8_t) (x >> (8 * i)); }
static inline uint64_t moc_eq_mask(uint64_t a, uint64_t b) { uint64_t x = a ^ b; return ((x | (0 - x)) >> 63) - 1; }
static inline uint64_t moc_gte_mask(uint64_t a, uint64_t b) { uint64_t q = a ^ ((a ^ b) | ((a - b) ^ b)); return (q >> 63) - 1; }
#define FStar_UInt64_eq_mask moc_eq_mask
#define FStar_UInt64_gte_mask moc_gte_mask
#define FStar_UInt128_add(a, b) ((a) + (b))
#define FStar_UInt128_add_mod(a, b) ((a) + (b))
#define FStar_UInt128_logand(a, b) ((a) & (b))
#define FStar_UInt128_shift_right(a, n) ((a) >> (n))
#define FStar_UInt128_uint64_to_uint128(a) ((uint128_t) (a))
#define FStar_UInt128_uint128_to_uint64(a) ((uint64_t) (a))
#define FStar_UInt128_mul_wide(a, b) ((uint128_t) (a) * (b))
static void Hacl_Curve25519_crypto_scalarmult(uint8_t *mypublic, uint8_t *secret, uint8_t *basepoint);
#include "x25519_hacl_body.h"
void moc_x25519(unsigned char out[32], unsigned char scalar[32], unsigned char u[32])
{
    Hacl_Curve25519_crypto_scalarmult(out, scalar, u);
}
#else
typedef int moc_x25519_not_used;
#endif
