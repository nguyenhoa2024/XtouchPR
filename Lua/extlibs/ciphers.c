/* Block ciphers and digests of openssl.lua that iOS does not offer (or only as deprecated calls): DES and Triple DES (FIPS 46-3), SM4 (GB/T 32907), RC4, ChaCha20 (RFC 8439),
   MD4 (RFC 1320), RIPEMD-160, SM3 (GB/T 32905), SHA-3 (FIPS 202). Written from the standards; checked against libcrypto in tests/extlibs.c. For scripts that talk to old services, not for new secrets. */
#include <string.h>
#include "extlibs/ciphers.h"

static uint32_t rol(uint32_t v, int n){ return n ? v << n | v >> (32 - n) : v; }
static uint32_t be32(const unsigned char *p){ return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3]; }
static uint32_t le32(const unsigned char *p){ return (uint32_t)p[3] << 24 | (uint32_t)p[2] << 16 | (uint32_t)p[1] << 8 | p[0]; }
static void put_be32(unsigned char *p, uint32_t v){ p[0] = (unsigned char)(v >> 24); p[1] = (unsigned char)(v >> 16); p[2] = (unsigned char)(v >> 8); p[3] = (unsigned char)v; }
static void put_le32(unsigned char *p, uint32_t v){ p[0] = (unsigned char)v; p[1] = (unsigned char)(v >> 8); p[2] = (unsigned char)(v >> 16); p[3] = (unsigned char)(v >> 24); }

/* ---------------- DES ---------------- */
static const unsigned char PC1[56] = {57,49,41,33,25,17,9,1,58,50,42,34,26,18,10,2,59,51,43,35,27,19,11,3,60,52,44,36,63,55,47,39,31,23,15,7,62,54,46,38,30,22,14,6,61,53,45,37,29,21,13,5,28,20,12,4};
static const unsigned char PC2[48] = {14,17,11,24,1,5,3,28,15,6,21,10,23,19,12,4,26,8,16,7,27,20,13,2,41,52,31,37,47,55,30,40,51,45,33,48,44,49,39,56,34,53,46,42,50,36,29,32};
static const unsigned char IP[64] = {58,50,42,34,26,18,10,2,60,52,44,36,28,20,12,4,62,54,46,38,30,22,14,6,64,56,48,40,32,24,16,8,57,49,41,33,25,17,9,1,59,51,43,35,27,19,11,3,61,53,45,37,29,21,13,5,63,55,47,39,31,23,15,7};
static const unsigned char PBOX[32] = {16,7,20,21,29,12,28,17,1,15,23,26,5,18,31,10,2,8,24,14,32,27,3,9,19,13,30,6,22,11,4,25};
static const unsigned char SBOX[8][64] = {
 {14,4,13,1,2,15,11,8,3,10,6,12,5,9,0,7,0,15,7,4,14,2,13,1,10,6,12,11,9,5,3,8,4,1,14,8,13,6,2,11,15,12,9,7,3,10,5,0,15,12,8,2,4,9,1,7,5,11,3,14,10,0,6,13},
 {15,1,8,14,6,11,3,4,9,7,2,13,12,0,5,10,3,13,4,7,15,2,8,14,12,0,1,10,6,9,11,5,0,14,7,11,10,4,13,1,5,8,12,6,9,3,2,15,13,8,10,1,3,15,4,2,11,6,7,12,0,5,14,9},
 {10,0,9,14,6,3,15,5,1,13,12,7,11,4,2,8,13,7,0,9,3,4,6,10,2,8,5,14,12,11,15,1,13,6,4,9,8,15,3,0,11,1,2,12,5,10,14,7,1,10,13,0,6,9,8,7,4,15,14,3,11,5,2,12},
 {7,13,14,3,0,6,9,10,1,2,8,5,11,12,4,15,13,8,11,5,6,15,0,3,4,7,2,12,1,10,14,9,10,6,9,0,12,11,7,13,15,1,3,14,5,2,8,4,3,15,0,6,10,1,13,8,9,4,5,11,12,7,2,14},
 {2,12,4,1,7,10,11,6,8,5,3,15,13,0,14,9,14,11,2,12,4,7,13,1,5,0,15,10,3,9,8,6,4,2,1,11,10,13,7,8,15,9,12,5,6,3,0,14,11,8,12,7,1,14,2,13,6,15,0,9,10,4,5,3},
 {12,1,10,15,9,2,6,8,0,13,3,4,14,7,5,11,10,15,4,2,7,12,9,5,6,1,13,14,0,11,3,8,9,14,15,5,2,8,12,3,7,0,4,10,1,13,11,6,4,3,2,12,9,5,15,10,11,14,1,7,6,0,8,13},
 {4,11,2,14,15,0,8,13,3,12,9,7,5,10,6,1,13,0,11,7,4,9,1,10,14,3,5,12,2,15,8,6,1,4,11,13,12,3,7,14,10,15,6,8,0,5,9,2,6,11,13,8,1,4,10,7,9,5,0,15,14,2,3,12},
 {13,2,8,4,6,15,11,1,10,9,3,14,5,0,12,7,1,15,13,8,10,3,7,4,12,5,6,11,0,14,9,2,7,11,4,1,9,12,14,2,0,6,10,13,15,3,5,8,2,1,14,7,4,10,8,13,15,12,9,0,3,5,6,11}};
static uint64_t pick(uint64_t v, int width, const unsigned char *t, int n){ uint64_t r = 0; for(int i = 0; i < n; i++) r = r << 1 | (v >> (width - t[i]) & 1); return r; }
static void des_key(const unsigned char *k, uint64_t *ks){
    uint64_t v = (uint64_t)be32(k) << 32 | be32(k + 4), cd = pick(v, 64, PC1, 56); uint32_t c = (uint32_t)(cd >> 28), d = (uint32_t)(cd & 0xfffffff);
    for(int i = 0; i < 16; i++){
        int s = i == 0 || i == 1 || i == 8 || i == 15 ? 1 : 2;
        c = (c << s | c >> (28 - s)) & 0xfffffff; d = (d << s | d >> (28 - s)) & 0xfffffff;
        ks[i] = pick((uint64_t)c << 28 | d, 56, PC2, 48);
    }
}
static uint32_t des_f(uint32_t r, uint64_t k){
    uint32_t v = 0, out = 0;
    for(int i = 0; i < 8; i++){                                            /* E: six bits for each box, the neighbours' edge bits included */
        unsigned six = (unsigned)(rol(r, (4 * i + 5) & 31) & 63) ^ (unsigned)(k >> (42 - 6 * i) & 63);
        v = v << 4 | SBOX[i][(six & 32) | (six & 1) << 4 | (six >> 1 & 15)];
    }
    for(int i = 0; i < 32; i++) out = out << 1 | (v >> (32 - PBOX[i]) & 1);
    return out;
}
static uint64_t des_rounds(uint64_t v, const uint64_t *ks, int enc){       /* without IP and its inverse, halves exchanged at the end */
    uint32_t l = (uint32_t)(v >> 32), r = (uint32_t)v;
    for(int i = 0; i < 16; i++){ uint32_t t = r; r = l ^ des_f(r, ks[enc ? i : 15 - i]); l = t; }
    return (uint64_t)r << 32 | l;
}
static void des_block(const uint64_t *ks, int keys, int enc, const unsigned char *in, unsigned char *out){
    uint64_t v = pick((uint64_t)be32(in) << 32 | be32(in + 4), 64, IP, 64), r = 0;
    if(keys == 1) v = des_rounds(v, ks, enc);
    else { v = des_rounds(v, enc ? ks : ks + 32, enc); v = des_rounds(v, ks + 16, !enc); v = des_rounds(v, enc ? ks + 32 : ks, enc); }
    for(int i = 0; i < 64; i++) r |= (v >> (63 - i) & 1) << (64 - IP[i]);
    put_be32(out, (uint32_t)(r >> 32)); put_be32(out + 4, (uint32_t)r);
}

/* ---------------- SM4 ---------------- */
static const unsigned char SM4S[256] = {
 0xd6,0x90,0xe9,0xfe,0xcc,0xe1,0x3d,0xb7,0x16,0xb6,0x14,0xc2,0x28,0xfb,0x2c,0x05,0x2b,0x67,0x9a,0x76,0x2a,0xbe,0x04,0xc3,0xaa,0x44,0x13,0x26,0x49,0x86,0x06,0x99,
 0x9c,0x42,0x50,0xf4,0x91,0xef,0x98,0x7a,0x33,0x54,0x0b,0x43,0xed,0xcf,0xac,0x62,0xe4,0xb3,0x1c,0xa9,0xc9,0x08,0xe8,0x95,0x80,0xdf,0x94,0xfa,0x75,0x8f,0x3f,0xa6,
 0x47,0x07,0xa7,0xfc,0xf3,0x73,0x17,0xba,0x83,0x59,0x3c,0x19,0xe6,0x85,0x4f,0xa8,0x68,0x6b,0x81,0xb2,0x71,0x64,0xda,0x8b,0xf8,0xeb,0x0f,0x4b,0x70,0x56,0x9d,0x35,
 0x1e,0x24,0x0e,0x5e,0x63,0x58,0xd1,0xa2,0x25,0x22,0x7c,0x3b,0x01,0x21,0x78,0x87,0xd4,0x00,0x46,0x57,0x9f,0xd3,0x27,0x52,0x4c,0x36,0x02,0xe7,0xa0,0xc4,0xc8,0x9e,
 0xea,0xbf,0x8a,0xd2,0x40,0xc7,0x38,0xb5,0xa3,0xf7,0xf2,0xce,0xf9,0x61,0x15,0xa1,0xe0,0xae,0x5d,0xa4,0x9b,0x34,0x1a,0x55,0xad,0x93,0x32,0x30,0xf5,0x8c,0xb1,0xe3,
 0x1d,0xf6,0xe2,0x2e,0x82,0x66,0xca,0x60,0xc0,0x29,0x23,0xab,0x0d,0x53,0x4e,0x6f,0xd5,0xdb,0x37,0x45,0xde,0xfd,0x8e,0x2f,0x03,0xff,0x6a,0x72,0x6d,0x6c,0x5b,0x51,
 0x8d,0x1b,0xaf,0x92,0xbb,0xdd,0xbc,0x7f,0x11,0xd9,0x5c,0x41,0x1f,0x10,0x5a,0xd8,0x0a,0xc1,0x31,0x88,0xa5,0xcd,0x7b,0xbd,0x2d,0x74,0xd0,0x12,0xb8,0xe5,0xb4,0xb0,
 0x89,0x69,0x97,0x4a,0x0c,0x96,0x77,0x7e,0x65,0xb9,0xf1,0x09,0xc5,0x6e,0xc6,0x84,0x18,0xf0,0x7d,0xec,0x3a,0xdc,0x4d,0x20,0x79,0xee,0x5f,0x3e,0xd7,0xcb,0x39,0x48};
static uint32_t sm4_tau(uint32_t v){ return (uint32_t)SM4S[v >> 24] << 24 | (uint32_t)SM4S[v >> 16 & 255] << 16 | (uint32_t)SM4S[v >> 8 & 255] << 8 | SM4S[v & 255]; }
static void sm4_key(const unsigned char *k, uint32_t *rk){
    static const uint32_t FK[4] = {0xa3b1bac6,0x56aa3350,0x677d9197,0xb27022dc}; uint32_t w[4]; for(int i = 0; i < 4; i++) w[i] = be32(k + 4 * i) ^ FK[i];
    for(int i = 0; i < 32; i++){
        uint32_t ck = 0; for(int j = 0; j < 4; j++) ck = ck << 8 | (uint32_t)((4 * i + j) * 7 & 255);
        uint32_t t = sm4_tau(w[(i + 1) & 3] ^ w[(i + 2) & 3] ^ w[(i + 3) & 3] ^ ck); rk[i] = w[i & 3] ^= t ^ rol(t, 13) ^ rol(t, 23);
    }
}
static void sm4_block(const uint32_t *rk, int enc, const unsigned char *in, unsigned char *out){
    uint32_t w[4]; for(int i = 0; i < 4; i++) w[i] = be32(in + 4 * i);
    for(int i = 0; i < 32; i++){ uint32_t t = sm4_tau(w[(i + 1) & 3] ^ w[(i + 2) & 3] ^ w[(i + 3) & 3] ^ rk[enc ? i : 31 - i]); w[i & 3] ^= t ^ rol(t, 2) ^ rol(t, 10) ^ rol(t, 18) ^ rol(t, 24); }
    for(int i = 0; i < 4; i++) put_be32(out + 4 * i, w[3 - i]);
}

void moc_block_key(int alg, const unsigned char *key, MocSchedule *s){
    if(alg == MOC_SM4){ sm4_key(key, s->w); return; }
    des_key(key, s->d); if(alg != MOC_DES){ des_key(key + 8, s->d + 16); des_key(alg == MOC_DES3 ? key + 16 : key, s->d + 32); }
}
void moc_block(int alg, const MocSchedule *s, int enc, const unsigned char *in, size_t n, unsigned char *out){
    if(alg == MOC_SM4) for(size_t i = 0; i < n; i += 16) sm4_block(s->w, enc, in + i, out + i);
    else for(size_t i = 0; i < n; i += 8) des_block(s->d, alg == MOC_DES ? 1 : 3, enc, in + i, out + i);
}

/* ---------------- stream ciphers ---------------- */
void moc_stream_key(int alg, const unsigned char *key, size_t klen, const unsigned char *iv, MocStream *s){
    memset(s, 0, sizeof *s);
    if(alg == MOC_RC4){
        for(int i = 0; i < 256; i++) s->s[i] = (unsigned char)i;
        for(int i = 0, j = 0; i < 256; i++){ j = (j + s->s[i] + key[(size_t)i % klen]) & 255; unsigned char t = s->s[i]; s->s[i] = s->s[j]; s->s[j] = t; }
        return;
    }
    static const char SIGMA[] = "expand 32-byte k"; for(int i = 0; i < 4; i++) s->w[i] = le32((const unsigned char*)SIGMA + 4 * i);
    for(int i = 0; i < 8; i++) s->w[4 + i] = le32(key + 4 * i);
    for(int i = 0; i < 4; i++) s->w[12 + i] = le32(iv + 4 * i);                     /* counter and nonce, as OpenSSL takes them */
}
void moc_stream(int alg, MocStream *s, const unsigned char *in, size_t n, unsigned char *out){
    if(alg == MOC_RC4){
        for(size_t k = 0; k < n; k++){ s->i = (s->i + 1) & 255; s->j = (s->j + s->s[s->i]) & 255; unsigned char t = s->s[s->i]; s->s[s->i] = s->s[s->j]; s->s[s->j] = t; out[k] = in[k] ^ s->s[(s->s[s->i] + s->s[s->j]) & 255]; }
        return;
    }
    for(size_t k = 0; k < n; k++){
        if(!s->i){
            uint32_t x[16]; memcpy(x, s->w, sizeof x);
#define QR(a,b,c,d) (x[a] += x[b], x[d] = rol(x[d] ^ x[a], 16), x[c] += x[d], x[b] = rol(x[b] ^ x[c], 12), x[a] += x[b], x[d] = rol(x[d] ^ x[a], 8), x[c] += x[d], x[b] = rol(x[b] ^ x[c], 7))
            for(int r = 0; r < 10; r++){ QR(0,4,8,12); QR(1,5,9,13); QR(2,6,10,14); QR(3,7,11,15); QR(0,5,10,15); QR(1,6,11,12); QR(2,7,8,13); QR(3,4,9,14); }
#undef QR
            for(int i = 0; i < 16; i++) put_le32(s->s + 4 * i, x[i] + s->w[i]);
            if(!++s->w[12]) s->w[13]++;
        }
        out[k] = in[k] ^ s->s[s->i]; s->i = (s->i + 1) & 63;
    }
}

/* ---------------- digests: one block ---------------- */
void moc_md4_block(uint32_t *s, const unsigned char *p){
    uint32_t x[16], v[4]; for(int i = 0; i < 16; i++) x[i] = le32(p + 4 * i); memcpy(v, s, sizeof v);
    static const unsigned char K[3][16] = {{0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15},{0,4,8,12,1,5,9,13,2,6,10,14,3,7,11,15},{0,8,4,12,2,10,6,14,1,9,5,13,3,11,7,15}}, R[3][4] = {{3,7,11,19},{3,5,9,13},{3,9,11,15}};
    for(int r = 0; r < 3; r++) for(int i = 0; i < 16; i++){
        uint32_t *a = &v[(16 - i) & 3], b = v[(17 - i) & 3], c = v[(18 - i) & 3], d = v[(19 - i) & 3];
        uint32_t f = r == 0 ? (b & c) | (~b & d) : r == 1 ? ((b & c) | (b & d) | (c & d)) + 0x5a827999 : (b ^ c ^ d) + 0x6ed9eba1;
        *a = rol(*a + f + x[K[r][i]], R[r][i & 3]);
    }
    for(int i = 0; i < 4; i++) s[i] += v[i];
}
void moc_rmd160_block(uint32_t *s, const unsigned char *p){
    static const unsigned char ZL[80] = {0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,7,4,13,1,10,6,15,3,12,0,9,5,2,14,11,8,3,10,14,4,9,15,8,1,2,7,0,6,13,11,5,12,1,9,11,10,0,8,12,4,13,3,7,15,14,5,6,2,4,0,5,9,7,12,2,10,14,1,3,8,11,6,15,13},
      ZR[80] = {5,14,7,0,9,2,11,4,13,6,15,8,1,10,3,12,6,11,3,7,0,13,5,10,14,15,8,12,4,9,1,2,15,5,1,3,7,14,6,9,11,8,12,2,10,0,4,13,8,6,4,1,3,11,15,0,5,12,2,13,9,7,10,14,12,15,10,4,1,5,8,7,6,2,13,14,0,3,9,11},
      SL[80] = {11,14,15,12,5,8,7,9,11,13,14,15,6,7,9,8,7,6,8,13,11,9,7,15,7,12,15,9,11,7,13,12,11,13,6,7,14,9,13,15,14,8,13,6,5,12,7,5,11,12,14,15,14,15,9,8,9,14,5,6,8,6,5,12,9,15,5,11,6,8,13,12,5,12,13,14,11,8,5,6},
      SR[80] = {8,9,9,11,13,15,15,5,7,7,8,11,14,14,12,6,9,13,15,7,12,8,9,11,7,7,12,7,6,15,13,11,9,7,15,11,8,6,6,14,12,13,5,14,13,13,7,5,15,5,8,11,14,14,6,14,6,9,12,9,12,5,15,8,8,5,12,9,12,5,14,6,8,13,6,5,15,13,11,11};
    static const uint32_t KL[5] = {0,0x5a827999,0x6ed9eba1,0x8f1bbcdc,0xa953fd4e}, KR[5] = {0x50a28be6,0x5c4dd124,0x6d703ef3,0x7a6d76e9,0};
    uint32_t x[16], v[2][5]; for(int i = 0; i < 16; i++) x[i] = le32(p + 4 * i);
    memcpy(v[0], s, 20); memcpy(v[1], s, 20);
    for(int i = 0; i < 80; i++) for(int w = 0; w < 2; w++){
        uint32_t *q = v[w], b = q[1], c = q[2], d = q[3]; int f = w ? 4 - i / 16 : i / 16;
        uint32_t t = f == 0 ? b ^ c ^ d : f == 1 ? (b & c) | (~b & d) : f == 2 ? (b | ~c) ^ d : f == 3 ? (b & d) | (c & ~d) : b ^ (c | ~d);
        t = rol(q[0] + t + x[w ? ZR[i] : ZL[i]] + (w ? KR : KL)[i / 16], w ? SR[i] : SL[i]) + q[4];
        q[0] = q[4]; q[4] = d; q[3] = rol(c, 10); q[2] = b; q[1] = t;
    }
    uint32_t t = s[1] + v[0][2] + v[1][3]; s[1] = s[2] + v[0][3] + v[1][4]; s[2] = s[3] + v[0][4] + v[1][0]; s[3] = s[4] + v[0][0] + v[1][1]; s[4] = s[0] + v[0][1] + v[1][2]; s[0] = t;
}
void moc_sm3_block(uint32_t *s, const unsigned char *p){
    uint32_t w[68], v[8]; for(int i = 0; i < 16; i++) w[i] = be32(p + 4 * i);
    for(int i = 16; i < 68; i++){ uint32_t t = w[i-16] ^ w[i-9] ^ rol(w[i-3], 15); w[i] = t ^ rol(t, 15) ^ rol(t, 23) ^ rol(w[i-13], 7) ^ w[i-6]; }
    memcpy(v, s, sizeof v);
    for(int i = 0; i < 64; i++){
        uint32_t a = v[0], b = v[1], c = v[2], e = v[4], f = v[5], g = v[6], ss1 = rol(rol(a, 12) + e + rol(i < 16 ? 0x79cc4519 : 0x7a879d8a, i & 31), 7), ss2 = ss1 ^ rol(a, 12);
        uint32_t t1 = (i < 16 ? a ^ b ^ c : (a & b) | (a & c) | (b & c)) + v[3] + ss2 + (w[i] ^ w[i+4]), t2 = (i < 16 ? e ^ f ^ g : (e & f) | (~e & g)) + v[7] + ss1 + w[i];
        v[3] = c; v[2] = rol(b, 9); v[1] = a; v[0] = t1; v[7] = g; v[6] = rol(f, 19); v[5] = e; v[4] = t2 ^ rol(t2, 9) ^ rol(t2, 17);
    }
    for(int i = 0; i < 8; i++) s[i] ^= v[i];
}
void moc_keccak(uint64_t *a){                                              /* Keccak-f[1600]; the round constants come from their shift register */
    static const unsigned char R[24] = {1,3,6,10,15,21,28,36,45,55,2,14,27,41,56,8,25,43,62,18,39,61,20,44}, T[24] = {10,7,11,17,18,3,5,16,8,21,24,4,15,23,19,13,12,2,20,14,22,9,6,1};
#define ROL64(v, n) ((v) << (n) | (v) >> (64 - (n)))
    unsigned lfsr = 1;
    for(int round = 0; round < 24; round++){
        uint64_t c[5], t;
        for(int x = 0; x < 5; x++) c[x] = a[x] ^ a[x+5] ^ a[x+10] ^ a[x+15] ^ a[x+20];
        for(int x = 0; x < 5; x++){ t = c[(x+4)%5] ^ ROL64(c[(x+1)%5], 1); for(int y = 0; y < 25; y += 5) a[x+y] ^= t; }
        t = a[1]; for(int i = 0; i < 24; i++){ uint64_t k = a[T[i]]; a[T[i]] = ROL64(t, R[i]); t = k; }
        for(int y = 0; y < 25; y += 5){ for(int x = 0; x < 5; x++) c[x] = a[x+y]; for(int x = 0; x < 5; x++) a[x+y] = c[x] ^ (~c[(x+1)%5] & c[(x+2)%5]); }
        for(int j = 0; j < 7; j++){ if(lfsr & 1) a[0] ^= (uint64_t)1 << ((1 << j) - 1); lfsr = lfsr << 1 ^ (lfsr & 0x80 ? 0x171 : 0); }
    }
#undef ROL64
}
