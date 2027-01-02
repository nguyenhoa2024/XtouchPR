#ifndef MOC_X25519_HACL_H
#define MOC_X25519_HACL_H
#if defined(__SIZEOF_INT128__) && !defined(MOC_GENERIC_X25519)
#define MOC_X25519_HACL
void moc_x25519(unsigned char out[32], unsigned char scalar[32], unsigned char u[32]);      /* RFC 7748, little-endian */
#endif
#endif
