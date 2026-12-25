/* Thư viện nguồn mở của handbook (xem extlibs.h): nạp module, khối băm, AES theo chế độ, hàm hệ thống cho unix.
   Tự viết. API tương thích nằm ở openssl.lua / unix.lua; ở đây chỉ có phần cần C. lcurl: third_party/lua-curl. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "extlibs/extlibs.h"
#include "extlibs/ciphers.h"
#include "lualib.h"
#include <string.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>
#include <limits.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/utsname.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <ifaddrs.h>
#include <pwd.h>
#include <grp.h>
#include "mocpath.h"      /* after every system header */
#undef chdir                 /* only H->chdir is called here; AutoBridge.c maps the path */

/* WEAK: bản dựng (hoặc test) không liên kết thư viện đó -> require báo lỗi rõ. */
extern int luaopen_lsqlite3(lua_State *L) __attribute__((weak));
extern void moc_lsqlite_set_host(int (*stopping)(void), int (*check)(lua_State *)) __attribute__((weak));
extern int luaopen_iconv(lua_State *L) __attribute__((weak));
extern int luaopen_socket_core(lua_State *L) __attribute__((weak));
extern int luaopen_mime_core(lua_State *L) __attribute__((weak));
extern void moc_luasocket_set_stop(int (*f)(void)) __attribute__((weak));
extern int luaopen_lcurl(lua_State *L) __attribute__((weak));               /* Lua-cURLv3 on libcurl: third_party/lua-curl, third_party/curl */
extern int luaopen_lcurl_safe(lua_State *L) __attribute__((weak));
extern void moc_lcurl_set_host(int (*stopping)(void), int (*check)(lua_State *)) __attribute__((weak));
extern int luaopen_openssl(lua_State *L) __attribute__((weak));             /* lua-openssl on OpenSSL: third_party/lua-openssl, scripts/build-openssl.sh. Without it openssl.lua and openssl_pk.c, a part of it on the hashes and ciphers below */
extern void moc_lossl_set_host(int (*stopping)(void), int (*check)(lua_State *)) __attribute__((weak));
/* AES-ECB không đệm của nền tảng (iOS: CommonCrypto; test: libcrypto). keylen 16/24/32, n chia hết cho 16; 0 = xong. */
extern int moc_host_aes_ecb(int encrypt, const unsigned char *key, size_t keylen, const unsigned char *in, size_t n, unsigned char *out) __attribute__((weak));

static const MocExtHost *H;
static void ext_check(lua_State *L){ if(H->stopping()) H->check(L); }

/* ---------------- băm theo luồng (md5 … sha512) trên các hàm khối của engine ---------------- */
#define HASH_MT "moc.ext.hash"
static const struct HashAlg { const char *name; int size, block; uint32_t iv[8]; uint64_t iv64[8]; } hash_algs[] = {
    {"md5",16,64,{0x67452301,0xefcdab89,0x98badcfe,0x10325476,0,0,0,0},{0}},
    {"sha1",20,64,{0x67452301,0xefcdab89,0x98badcfe,0x10325476,0xc3d2e1f0,0,0,0},{0}},
    {"sha224",28,64,{0xc1059ed8,0x367cd507,0x3070dd17,0xf70e5939,0xffc00b31,0x68581511,0x64f98fa7,0xbefa4fa4},{0}},
    {"sha256",32,64,{0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19},{0}},
    {"sha384",48,128,{0},{0xcbbb9d5dc1059ed8ull,0x629a292a367cd507ull,0x9159015a3070dd17ull,0x152fecd8f70e5939ull,0x67332667ffc00b31ull,0x8eb44a8768581511ull,0xdb0c2e0d64f98fa7ull,0x47b5481dbefa4fa4ull}},
    {"sha512",64,128,{0},{0x6a09e667f3bcc908ull,0xbb67ae8584caa73bull,0x3c6ef372fe94f82bull,0xa54ff53a5f1d36f1ull,0x510e527fade682d1ull,0x9b05688c2b3e6c1full,0x1f83d9abfb41bd6bull,0x5be0cd19137e2179ull}},
    {"md4",16,64,{0x67452301,0xefcdab89,0x98badcfe,0x10325476,0,0,0,0},{0}},
    {"ripemd160",20,64,{0x67452301,0xefcdab89,0x98badcfe,0x10325476,0xc3d2e1f0,0,0,0},{0}},
    {"sm3",32,64,{0x7380166f,0x4914b2b9,0x172442d7,0xda8a0600,0xa96f30bc,0x163138aa,0xe38dee4d,0xb0fb0e4e},{0}},
    {"sha3-224",28,144,{0},{0}}, {"sha3-256",32,136,{0},{0}}, {"sha3-384",48,104,{0},{0}}, {"sha3-512",64,72,{0},{0}}};
enum { HA_MD5, HA_SHA1, HA_MD4 = 6, HA_RMD160, HA_SM3, HA_SHA3 };           /* places in the list */
#define HA(h) ((int)((h)->a - hash_algs))
typedef struct { const struct HashAlg *a; uint32_t s[8]; uint64_t l[25]; uint64_t total; size_t have; unsigned char buf[144]; } Hash;
static void hash_block(Hash *h, const unsigned char *p){
    if(HA(h) >= HA_SHA3){ for(int i = 0; i < h->a->block; i++) h->l[i/8] ^= (uint64_t)p[i] << (8 * (i & 7)); moc_keccak(h->l); }
    else if(HA(h) >= HA_MD4) (HA(h) == HA_MD4 ? moc_md4_block : HA(h) == HA_RMD160 ? moc_rmd160_block : moc_sm3_block)(h->s, p);
    else if(h->a->block == 128) H->sha512(h->l, p);
    else (h->a == hash_algs ? H->md5 : h->a == hash_algs + 1 ? H->sha1 : H->sha256)(h->s, p);
}
static void hash_start(Hash *h, const struct HashAlg *a){ memset(h, 0, sizeof *h); h->a = a; memcpy(h->s, a->iv, sizeof h->s); memcpy(h->l, a->iv64, sizeof a->iv64); }
static void hash_add(lua_State *L, Hash *h, const unsigned char *p, size_t n){
    size_t bs = (size_t)h->a->block, i = 0, blocks = 0;
    h->total += n;
    if(h->have){
        size_t k = bs - h->have; if(k > n) k = n;
        memcpy(h->buf + h->have, p, k); h->have += k; i = k;
        if(h->have < bs) return;
        hash_block(h, h->buf); h->have = 0;
    }
    for(; n - i >= bs; i += bs){ hash_block(h, p + i); if(!(++blocks & 8191)) ext_check(L); }
    memcpy(h->buf, p + i, n - i); h->have = n - i;
}
static void hash_out(Hash h, unsigned char *out){                       /* tham trị: ngữ cảnh gốc dùng tiếp được */
    int bs = h.a->block, len = bs / 8, md5 = HA(&h) == HA_MD5 || HA(&h) == HA_MD4 || HA(&h) == HA_RMD160;             /* md5: least significant byte first */
    if(HA(&h) >= HA_SHA3){
        memset(h.buf + h.have, 0, (size_t)bs - h.have); h.buf[h.have] = 6; h.buf[bs - 1] |= 0x80; hash_block(&h, h.buf);
        for(int k = 0; k < h.a->size; k++) out[k] = (unsigned char)(h.l[k/8] >> (8 * (k & 7)));
        return;
    }
    uint64_t bits = h.total * 8;
    h.buf[h.have++] = 0x80;
    if(h.have > (size_t)(bs - len)){ memset(h.buf + h.have, 0, (size_t)bs - h.have); hash_block(&h, h.buf); h.have = 0; }
    memset(h.buf + h.have, 0, (size_t)bs - h.have);
    for(int k = 0; k < 8; k++) h.buf[md5 ? bs - 8 + k : bs - 1 - k] = (unsigned char)(bits >> (8 * k));
    if(len == 16) h.buf[bs - 9] = (unsigned char)(h.total >> 61);
    hash_block(&h, h.buf);
    for(int k = 0; k < h.a->size; k++)
        out[k] = bs == 128 ? (unsigned char)(h.l[k/8] >> (56 - 8*(k%8))) : (unsigned char)(h.s[k/4] >> (md5 ? 8*(k%4) : 24 - 8*(k%4)));
}
static const struct HashAlg *hash_alg(lua_State *L, int idx){
    const char *n = luaL_checkstring(L, idx);
    for(size_t i = 0; i < sizeof hash_algs / sizeof *hash_algs; i++) if(!strcmp(n, hash_algs[i].name)) return &hash_algs[i];
    luaL_argerror(L, idx, "thuật toán băm không có"); return NULL;
}
static int l_hash_new(lua_State *L){ const struct HashAlg *a = hash_alg(L,1); hash_start((Hash*)lua_newuserdatauv(L, sizeof(Hash), 0), a); luaL_setmetatable(L, HASH_MT); return 1; }
static int l_hash_update(lua_State *L){ size_t n; Hash *h = luaL_checkudata(L,1,HASH_MT); const char *s = luaL_checklstring(L,2,&n); hash_add(L, h, (const unsigned char*)s, n); return 0; }
static int l_hash_final(lua_State *L){ unsigned char d[64]; Hash *h = luaL_checkudata(L,1,HASH_MT); hash_out(*h, d); lua_pushlstring(L, (char*)d, (size_t)h->a->size); return 1; }
static int l_hash_reset(lua_State *L){ Hash *h = luaL_checkudata(L,1,HASH_MT); hash_start(h, h->a); return 0; }
static int l_hash_clone(lua_State *L){ Hash *h = luaL_checkudata(L,1,HASH_MT); memcpy(lua_newuserdatauv(L, sizeof *h, 0), h, sizeof *h); luaL_setmetatable(L, HASH_MT); return 1; }

/* ---------------- AES: chế độ khối trên nguyên thuỷ ECB của nền tảng ---------------- */
#define AES_MT "moc.ext.aes"
enum { M_ECB, M_CBC, M_CTR, M_CFB, M_OFB, M_GCM, M_CFB8, M_STREAM };
#define AES_CHUNK 4096
typedef struct {
    int mode, enc, pad, key_set, iv_set, done, alg;       /* alg: MOC_AES = the system's block, else ciphers.c */
    size_t bs, klen, ivlen, have, taglen;               /* have: byte đang giữ (ECB/CBC) hoặc vị trí trong khối dòng khoá (CTR/CFB/OFB/GCM) */
    uint64_t aad, ct;
    unsigned char key[32], iv[16], fb[16], ks[16], buf[16], y[16], j0[16], tag[16];   /* fb: khối móc xích/bộ đếm; y: GHASH */
    uint64_t hh[16], hl[16];
    union { MocSchedule block; MocStream stream; } own;
} Aes;
static int aes_ecb(const Aes *a, int enc, const unsigned char *in, size_t n, unsigned char *out){
    if(a->alg != MOC_AES){ moc_block(a->alg, &a->own.block, enc, in, n, out); return 0; }
    return moc_host_aes_ecb ? moc_host_aes_ecb(enc, a->key, a->klen, in, n, out) : 1;
}
static void aes_wipe(void *p, size_t n){ volatile unsigned char *v = p; while(n--) *v++ = 0; }
static void xor16(unsigned char *d, const unsigned char *a, const unsigned char *b){ for(int i = 0; i < 16; i++) d[i] = a[i] ^ b[i]; }
static void ctr_inc(unsigned char *c, int bytes){ for(int i = 15; i >= 16 - bytes && !++c[i]; i--){} }
static uint64_t be64(const unsigned char *p){ uint64_t v = 0; for(int i = 0; i < 8; i++) v = v << 8 | p[i]; return v; }
static void put64(unsigned char *p, uint64_t v){ for(int i = 0; i < 8; i++) p[i] = (unsigned char)(v >> (56 - 8*i)); }
/* GHASH: bảng 4 bit (NIST SP 800-38D, cách của Shoup). */
static void gh_init(Aes *a, const unsigned char *h){
    uint64_t vh = be64(h), vl = be64(h + 8);
    a->hh[0] = a->hl[0] = 0; a->hh[8] = vh; a->hl[8] = vl;
    for(int i = 4; i > 0; i >>= 1){
        uint64_t t = (vl & 1) ? 0xe100000000000000ull : 0;
        vl = vh << 63 | vl >> 1; vh = vh >> 1 ^ t;
        a->hh[i] = vh; a->hl[i] = vl;
    }
    for(int i = 2; i <= 8; i *= 2) for(int j = 1; j < i; j++){ a->hh[i+j] = a->hh[i] ^ a->hh[j]; a->hl[i+j] = a->hl[i] ^ a->hl[j]; }
}
static void gh_mul(const Aes *a, unsigned char *y){
    static const uint16_t red[16] = {0x0000,0x1c20,0x3840,0x2460,0x7080,0x6ca0,0x48c0,0x54e0,0xe100,0xfd20,0xd940,0xc560,0x9180,0x8da0,0xa9c0,0xb5e0};
    uint64_t zh = 0, zl = 0;
    for(int i = 31; i >= 0; i--){
        int nib = i & 1 ? y[i/2] & 15 : y[i/2] >> 4;
        if(i != 31){ int r = (int)(zl & 15); zl = zh << 60 | zl >> 4; zh = zh >> 4 ^ (uint64_t)red[r] << 48; }
        zh ^= a->hh[nib]; zl ^= a->hl[nib];
    }
    put64(y, zh); put64(y + 8, zl);
}
static void gh_bytes(const Aes *a, unsigned char *y, uint64_t *pos, const unsigned char *p, size_t n){
    while(n){
        size_t o = (size_t)(*pos & 15), k = 16 - o; if(k > n) k = n;
        for(size_t i = 0; i < k; i++) y[o+i] ^= p[i];
        *pos += k; p += k; n -= k;
        if(!(*pos & 15)) gh_mul(a, y);
    }
}
static void gh_pad(const Aes *a, unsigned char *y, uint64_t pos){ if(pos & 15) gh_mul(a, y); }
static void gh_lens(const Aes *a, unsigned char *y, uint64_t x, uint64_t z){
    unsigned char b[16]; put64(b, x * 8); put64(b + 8, z * 8); xor16(y, y, b); gh_mul(a, y);
}
static Aes *aes_check(lua_State *L){ return (Aes*)luaL_checkudata(L, 1, AES_MT); }
static int aes_fail(lua_State *L, const char *why, int code){ lua_pushnil(L); lua_pushstring(L, why); lua_pushinteger(L, code); return 3; }
#define EVP_CODE(reason) (6 << 23 | (reason))                           /* cách gói mã lỗi của OpenSSL 3 (ERR_LIB_EVP = 6) */
static int aes_nohost(lua_State *L){ return aes_fail(L, "openssl.cipher: AES của hệ thống không khả dụng", EVP_CODE(134)); }
static int l_aes_new(lua_State *L){
    static const char *const modes[] = {"ecb","cbc","ctr","cfb","ofb","gcm","cfb8","stream",NULL}; static const char *const algs[] = {"aes","des","des2","des3","sm4","rc4","chacha20",NULL};
    int mode = luaL_checkoption(L,1,NULL,modes); lua_Integer klen = luaL_checkinteger(L,2); int enc = lua_toboolean(L,3), alg = luaL_checkoption(L,4,"aes",algs);
    static const unsigned char KLEN[] = {0,8,16,24,16,16,32}; luaL_argcheck(L, alg == MOC_AES ? klen == 16 || klen == 24 || klen == 32 : klen == KLEN[alg], 2, "độ dài khoá");
    luaL_argcheck(L, (mode == M_STREAM) == (alg >= MOC_RC4) && (alg == MOC_AES || mode != M_GCM) && (alg == MOC_AES || alg == MOC_SM4 || mode != M_CTR), 1, "mode");
    Aes *a = (Aes*)lua_newuserdatauv(L, sizeof *a, 0); memset(a, 0, sizeof *a);
    a->mode = mode; a->klen = (size_t)klen; a->enc = enc; a->pad = 1; a->alg = alg; a->bs = alg >= MOC_DES && alg <= MOC_DES3 ? 8 : 16; a->ivlen = mode == M_GCM ? 12 : a->bs;
    luaL_setmetatable(L, AES_MT); return 1;
}
static int l_aes_gc(lua_State *L){ aes_wipe(aes_check(L), sizeof(Aes)); return 0; }
/* a:init(khoá|nil, iv|nil[, mã hoá]) — khoá/IV ngắn được đệm byte 0, dài bị cắt (như lua-openssl). */
static int l_aes_init(lua_State *L){
    Aes *a = aes_check(L); size_t kn = 0, vn = 0;
    const char *k = luaL_optlstring(L,2,NULL,&kn), *v = luaL_optlstring(L,3,NULL,&vn);
    if(!lua_isnoneornil(L,4)) a->enc = lua_toboolean(L,4);
    if(k){ memset(a->key, 0, sizeof a->key); memcpy(a->key, k, kn < a->klen ? kn : a->klen); a->key_set = 1; if(a->alg != MOC_AES && a->alg <= MOC_SM4) moc_block_key(a->alg, a->key, &a->own.block); }
    a->have = 0; a->taglen = 0; a->aad = a->ct = 0; a->done = 0; memset(a->y, 0, 16);
    if(a->mode != M_GCM){
        if(vn){ memset(a->iv, 0, 16); memcpy(a->iv, v, vn < a->bs ? vn : a->bs); }
        memcpy(a->fb, a->iv, 16); if(a->mode == M_STREAM && a->key_set) moc_stream_key(a->alg, a->key, a->klen, a->iv, &a->own.stream);
        lua_pushboolean(L,1); return 1;
    }
    if(k){ unsigned char z[16] = {0}, h[16]; if(aes_ecb(a, 1, z, 16, h)) return aes_nohost(L); gh_init(a, h); a->iv_set = 0; }
    if(vn && a->key_set){
        memset(a->j0, 0, 16);
        if(a->ivlen == 12){ memcpy(a->j0, v, vn < 12 ? vn : 12); a->j0[15] = 1; }
        else {
            uint64_t pos = 0; size_t n = vn < a->ivlen ? vn : a->ivlen; static const unsigned char z[16] = {0};
            gh_bytes(a, a->j0, &pos, (const unsigned char*)v, n);
            for(size_t left = a->ivlen - n; left;){ size_t c = left < 16 ? left : 16; gh_bytes(a, a->j0, &pos, z, c); left -= c; }
            gh_pad(a, a->j0, pos); gh_lens(a, a->j0, 0, a->ivlen);
        }
        a->iv_set = 1;
    }
    memcpy(a->fb, a->j0, 16);
    lua_pushboolean(L,1); return 1;
}
static int l_aes_padding(lua_State *L){ aes_check(L)->pad = lua_toboolean(L,2); return 0; }
static int l_aes_ivlen(lua_State *L){
    Aes *a = aes_check(L); lua_Integer n = luaL_checkinteger(L,2);
    if(a->mode != M_GCM || n < 1 || n > 1024) return aes_fail(L, "openssl.cipher: độ dài IV không hợp lệ cho thuật toán này", EVP_CODE(194));
    if(a->ivlen != (size_t)n){ a->ivlen = (size_t)n; a->iv_set = 0; }
    lua_pushboolean(L,1); return 1;
}
/* Dòng khoá: sinh n byte kế tiếp XOR vào out. CTR/GCM theo khối lớn; OFB tuần tự. */
static int aes_stream(lua_State *L, Aes *a, const unsigned char *in, size_t n, unsigned char *out){
    unsigned char cnt[AES_CHUNK], ks[AES_CHUNK]; size_t i = 0;
    while(i < n && a->have){ out[i] = in[i] ^ a->ks[a->have]; a->have = (a->have + 1) & (a->bs - 1); i++; }
    for(int turn = 1; i < n; turn++){
        size_t m = n - i < AES_CHUNK ? n - i : AES_CHUNK, full = (m + a->bs - 1) / a->bs * a->bs;
        if(a->mode == M_OFB){ for(size_t b = 0; b < full; b += a->bs){ if(aes_ecb(a, 1, a->fb, a->bs, ks + b)) return 1; memcpy(a->fb, ks + b, a->bs); } }
        else {
            for(size_t b = 0; b < full; b += 16){
                if(a->mode == M_GCM) ctr_inc(a->fb, 4);                    /* J0 + 1 là khối đầu */
                memcpy(cnt + b, a->fb, 16);
                if(a->mode == M_CTR) ctr_inc(a->fb, 16);
            }
            if(aes_ecb(a, 1, cnt, full, ks)) return 1;
        }
        for(size_t b = 0; b < m; b++) out[i+b] = in[i+b] ^ ks[b];
        i += m;
        if(m & (a->bs - 1)){ memcpy(a->ks, ks + full - a->bs, a->bs); a->have = m & (a->bs - 1); }
        if(!(turn & 15)) ext_check(L);
    }
    return 0;
}
static int aes_cfb(lua_State *L, Aes *a, const unsigned char *in, size_t n, unsigned char *out){
    if(a->mode == M_CFB8){                                                 /* one byte of E(fb) for each byte, the cipher text is shifted in */
        for(size_t i = 0; i < n; i++){
            unsigned char e[16], c = in[i]; if(aes_ecb(a, 1, a->fb, a->bs, e)) return 1;
            out[i] = c ^ e[0]; memmove(a->fb, a->fb + 1, a->bs - 1); a->fb[a->bs - 1] = a->enc ? out[i] : c;
            if(!((i + 1) & 8191)) ext_check(L);
        }
        return 0;
    }
    for(size_t i = 0; i < n; i++){                                         /* fb = E(khối mã trước), thay dần bằng byte mã */
        if(!a->have && aes_ecb(a, 1, a->fb, a->bs, a->fb)) return 1;
        unsigned char c = in[i], x = c ^ a->fb[a->have];
        a->fb[a->have] = a->enc ? x : c; out[i] = x;
        a->have = (a->have + 1) & (a->bs - 1);
        if(!((i + 1) & 65535)) ext_check(L);
    }
    return 0;
}
/* ECB/CBC trên n byte (chia hết cỡ khối). */
static int aes_blocks(lua_State *L, Aes *a, const unsigned char *in, size_t n, unsigned char *out){
    size_t bs = a->bs;
    for(size_t i = 0, turn = 1; i < n; turn++){
        if(a->mode == M_CBC && a->enc){
            unsigned char x[16]; for(size_t b = 0; b < bs; b++) x[b] = in[i+b] ^ a->fb[b];
            if(aes_ecb(a, 1, x, bs, out + i)) return 1;
            memcpy(a->fb, out + i, bs); i += bs;
            if(!(turn & 4095)) ext_check(L);
            continue;
        }
        size_t m = n - i < AES_CHUNK ? n - i : AES_CHUNK;
        if(aes_ecb(a, a->enc, in + i, m, out + i)) return 1;
        if(a->mode == M_CBC){ for(size_t b = 0; b < m; b++) out[i+b] ^= b < bs ? a->fb[b] : in[i+b-bs]; memcpy(a->fb, in + i + m - bs, bs); }
        i += m;
        if(!(turn & 15)) ext_check(L);
    }
    return 0;
}
static int l_aes_update(lua_State *L){
    Aes *a = aes_check(L); size_t n; const unsigned char *in = (const unsigned char*)luaL_checklstring(L,2,&n);
    if(!a->key_set) return aes_fail(L, "openssl.cipher: chưa có khoá (gọi init)", EVP_CODE(154));
    if(n > SIZE_MAX - 64) return luaL_error(L, "openssl.cipher: dữ liệu quá lớn");
    if(a->mode == M_GCM && (!a->iv_set || a->done)) return aes_fail(L, "openssl.cipher: GCM cần khoá và IV mới (gọi init)", EVP_CODE(154));
    if(lua_toboolean(L,3)){                                                /* AAD */
        if(a->mode != M_GCM) return aes_fail(L, "openssl.cipher: chỉ GCM nhận AAD", EVP_CODE(132));
        if(a->ct) return aes_fail(L, "openssl.cipher: AAD phải đưa trước dữ liệu", EVP_CODE(132));
        gh_bytes(a, a->y, &a->aad, in, n);
        lua_pushliteral(L,""); return 1;
    }
    luaL_Buffer B; unsigned char *out = (unsigned char*)luaL_buffinitsize(L, &B, n + 32); size_t w = 0; int bad = 0;
    switch(a->mode){
    case M_CTR: case M_OFB: bad = aes_stream(L, a, in, n, out); w = n; break;
    case M_CFB: case M_CFB8: bad = aes_cfb(L, a, in, n, out); w = n; break;
    case M_STREAM: moc_stream(a->alg, &a->own.stream, in, n, out); w = n; break;
    case M_GCM:
        if(!n) break;
        if(!a->ct) gh_pad(a, a->y, a->aad);
        if(!a->enc) gh_bytes(a, a->y, &a->ct, in, n);
        bad = aes_stream(L, a, in, n, out);
        if(a->enc) gh_bytes(a, a->y, &a->ct, out, n);
        w = n; break;
    default: {
        int hold = !a->enc && a->pad;                                     /* giải mã có đệm: luôn giữ lại khối đủ cuối cùng */
        size_t i = 0;
        if(a->have){
            size_t k = a->bs - a->have; if(k > n) k = n;
            memcpy(a->buf + a->have, in, k); a->have += k; i = k;
            if(a->have == a->bs && !(hold && i == n)){ bad = aes_blocks(L, a, a->buf, a->bs, out); w = a->bs; a->have = 0; }
        }
        if(!bad && !a->have && n > i){
            size_t m = (n - i) / a->bs * a->bs; if(hold && m && m == n - i) m -= a->bs;
            bad = aes_blocks(L, a, in + i, m, out + w); w += m; i += m;
            memcpy(a->buf, in + i, n - i); a->have = n - i;
        } }
    }
    if(bad){ lua_settop(L,3); return aes_nohost(L); }
    luaL_pushresultsize(&B, w);
    return 1;
}
static void gcm_tag(Aes *a, unsigned char *t){
    unsigned char y[16], e[16]; memcpy(y, a->y, 16);
    gh_pad(a, y, a->ct ? a->ct : a->aad); gh_lens(a, y, a->aad, a->ct);
    if(aes_ecb(a, 1, a->j0, 16, e)) memset(e, 0, 16);
    xor16(t, y, e);
}
static int l_aes_final(lua_State *L){
    Aes *a = aes_check(L); unsigned char out[16];
    if(!a->key_set) return aes_fail(L, "openssl.cipher: chưa có khoá (gọi init)", EVP_CODE(154));
    if(a->mode == M_GCM){
        if(!a->iv_set || a->done) return aes_fail(L, "openssl.cipher: GCM cần khoá và IV mới (gọi init)", EVP_CODE(154));
        unsigned char t[16]; gcm_tag(a, t); a->done = 1;
        if(a->enc){ memcpy(a->tag, t, 16); a->taglen = 16; }
        else {
            unsigned d = a->taglen == 0; for(size_t i = 0; i < a->taglen; i++) d |= t[i] ^ a->tag[i];    /* thời gian không phụ thuộc vị trí sai */
            aes_wipe(t, sizeof t);
            if(d){ lua_pushnil(L); lua_pushliteral(L, "openssl.cipher: thẻ xác thực GCM sai hoặc chưa đặt (sai khoá, IV, AAD hoặc dữ liệu)"); return 2; }
        }
        lua_pushliteral(L,""); return 1;
    }
    if(a->mode != M_ECB && a->mode != M_CBC){ lua_pushliteral(L,""); return 1; }
    size_t bs = a->bs;
    if(a->enc){
        if(!a->pad){ if(a->have) return aes_fail(L, "data not multiple of block length", 101183626); lua_pushliteral(L,""); return 1; }
        memset(a->buf + a->have, (int)(bs - a->have), bs - a->have); a->have = 0;
        if(aes_blocks(L, a, a->buf, bs, out)) return aes_nohost(L);
        lua_pushlstring(L, (char*)out, bs); return 1;
    }
    if(!a->pad){ if(a->have) return aes_fail(L, "wrong final block length", 101077101); lua_pushliteral(L,""); return 1; }
    if(a->have != bs) return aes_fail(L, "wrong final block length", 101077101);
    if(aes_blocks(L, a, a->buf, bs, out)) return aes_nohost(L);
    a->have = 0;
    unsigned p = out[bs-1], bad = p == 0 || p > bs;
    for(unsigned i = 0; !bad && i < p; i++) bad = out[bs-1-i] != p;
    if(bad) return aes_fail(L, "bad decrypt", 101077092);
    lua_pushlstring(L, (char*)out, bs - p); return 1;
}
static int l_aes_get_tag(lua_State *L){
    Aes *a = aes_check(L); lua_Integer n = luaL_checkinteger(L,2);
    if(a->mode != M_GCM || !a->enc || !a->done || n < 1 || n > 16) return aes_fail(L, "openssl.cipher: chỉ lấy được thẻ sau final() khi mã hoá GCM", EVP_CODE(133));
    lua_pushlstring(L, (char*)a->tag, (size_t)n); return 1;
}
static int l_aes_set_tag(lua_State *L){
    Aes *a = aes_check(L); size_t n; const char *t = luaL_checklstring(L,2,&n);
    if(a->mode != M_GCM || a->enc || !n || n > 16) return aes_fail(L, "openssl.cipher: thẻ dài 1..16 byte, chỉ khi giải mã GCM", EVP_CODE(133));
    memcpy(a->tag, t, n); a->taglen = n; lua_pushboolean(L,1); return 1;
}

/* ---------------- unix: quy ước lỗi của lunix — nil|false, thông báo, errno ---------------- */
static int uerr(lua_State *L, int e, int is_nil){ if(is_nil) lua_pushnil(L); else lua_pushboolean(L,0); lua_pushstring(L, strerror(e)); lua_pushinteger(L, e); return 3; }
static int ures(lua_State *L, int rc){ if(rc) return uerr(L, errno, 0); lua_pushboolean(L,1); return 1; }
static const char *upath(lua_State *L, int i){
    size_t n; const char *p = luaL_checklstring(L,i,&n);
    if(strlen(p) != n) luaL_argerror(L, i, "đường dẫn chứa byte 0");
    char b[MOC_PATH_MAX]; const char *m = moc_path_map(p,b);                 /* also for access() and truncate(), which have no wrapper */
    if(m != p){ lua_pushstring(L,m); lua_replace(L,i); p = lua_tostring(L,i); }
    return p;
}
/* Đường dẫn hoặc tệp của io.open. Số mô tả tệp: không nhận (đó có thể là tệp/ổ cắm của chính ứng dụng). */
static int ufd(lua_State *L, int i, const char **path){
    luaL_Stream *f = (luaL_Stream*)luaL_testudata(L, i, LUA_FILEHANDLE);
    if(f){ if(!f->closef) luaL_argerror(L, i, "tệp đã đóng"); return fileno(f->f); }
    if(lua_type(L,i) == LUA_TNUMBER) luaL_argerror(L, i, "số mô tả tệp chưa hỗ trợ trong XtouchPR (dùng đường dẫn hoặc tệp io.open)");
    *path = upath(L,i); return -1;
}
static mode_t uumask(void){ mode_t m = umask(077); umask(m); return m; }     /* đọc phải đặt: khe hở chỉ tạo tệp với quyền HẸP hơn */
/* Quyền: số nguyên (kể cả 420.0), chuỗi số ("0644") hoặc ký hiệu chmod(1) ("u+rw,go-w", "a=rX"). cur = quyền hiện tại. */
static mode_t umode(lua_State *L, int i, mode_t def, mode_t cur){
    if(lua_isnoneornil(L,i)) return def;
    if(lua_type(L,i) == LUA_TNUMBER){
        int ok; lua_Integer v = lua_tointegerx(L,i,&ok);
        luaL_argcheck(L, ok && v >= 0 && v <= 07777, i, "quyền phải là số nguyên 0..4095 (0o7777)");
        return (mode_t)v;
    }
    const char *s = upath(L,i); char *end;
    long v = strtol(s, &end, 0);
    if(end != s && !*end){ luaL_argcheck(L, v >= 0 && v <= 07777, i, "quyền ngoài 0..07777"); return (mode_t)v; }
    mode_t m = cur & 07777, mask = uumask();
    for(;;){
        mode_t who = 0; int any = 0;
        for(;; s++){ if(*s == 'u') who |= 04700; else if(*s == 'g') who |= 02070; else if(*s == 'o') who |= 01007; else if(*s == 'a') who |= 07777; else break; any = 1; }
        if(!any) who = 07777 & ~mask;                                    /* như chmod(1): không ghi ai -> trừ umask */
        if(!*s || !strchr("+-=", *s)) luaL_argerror(L, i, "chuỗi quyền không hợp lệ (vd. \"0644\", \"u+rw,go-w\")");
        while(*s && strchr("+-=", *s)){
            char op = *s++; mode_t p = 0;
            for(;; s++){
                if(*s == 'r') p |= 0444; else if(*s == 'w') p |= 0222; else if(*s == 'x') p |= 0111;
                else if(*s == 'X'){ if(S_ISDIR(cur) || (cur & 0111)) p |= 0111; }
                else if(*s == 's') p |= 06000; else if(*s == 't') p |= 01000;
                else if(*s == 'u') p |= (m >> 6 & 7) * 0111; else if(*s == 'g') p |= (m >> 3 & 7) * 0111; else if(*s == 'o') p |= (m & 7) * 0111;
                else break;
            }
            p &= who;
            if(op == '+') m |= p; else if(op == '-') m &= ~p; else m = (m & ~(any ? who : (mode_t)0777)) | p;
        }
        if(*s == ',') { s++; continue; }
        if(*s) luaL_argerror(L, i, "chuỗi quyền không hợp lệ (vd. \"0644\", \"u+rw,go-w\")");
        return m;
    }
}
static int u_chmod(lua_State *L){
    const char *p = NULL; int fd = ufd(L,1,&p); struct stat st; memset(&st, 0, sizeof st);
    luaL_checkany(L,2);
    if(lua_type(L,2) != LUA_TNUMBER && (fd >= 0 ? fstat(fd,&st) : stat(p,&st))) return uerr(L, errno, 0);
    mode_t m = umode(L, 2, 0, st.st_mode);
    return ures(L, fd >= 0 ? fchmod(fd,m) : chmod(p,m));
}
/* uid/gid: số, tên, hoặc bỏ trống = giữ nguyên. */
static long long uid_arg(lua_State *L, int i, int group){
    if(lua_isnoneornil(L,i)) return -1;
    if(lua_type(L,i) == LUA_TNUMBER){ lua_Integer v = luaL_checkinteger(L,i); luaL_argcheck(L, v >= -1 && v <= (lua_Integer)UINT32_MAX, i, "uid/gid ngoài khoảng"); return v; }
    const char *n = luaL_checkstring(L,i);
    if(group){ struct group *g = getgrnam(n); if(g) return (long long)g->gr_gid; }
    else { struct passwd *w = getpwnam(n); if(w) return (long long)w->pw_uid; }
    return luaL_argerror(L, i, group ? "không có nhóm này" : "không có người dùng này");
}
static int u_chown(lua_State *L){
    const char *p = NULL; int fd = ufd(L,1,&p); uid_t u = (uid_t)uid_arg(L,2,0); gid_t g = (gid_t)uid_arg(L,3,1);
    return ures(L, fd >= 0 ? fchown(fd,u,g) : chown(p,u,g));
}
static int u_lchown(lua_State *L){ const char *p = upath(L,1); uid_t u = (uid_t)uid_arg(L,2,0); gid_t g = (gid_t)uid_arg(L,3,1); return ures(L, lchown(p,u,g)); }
static int u_link(lua_State *L){ return ures(L, link(upath(L,1), upath(L,2))); }
static int u_symlink(lua_State *L){ return ures(L, symlink(upath(L,1), upath(L,2))); }
static int u_rename(lua_State *L){ return ures(L, rename(upath(L,1), upath(L,2))); }
static int u_rmdir(lua_State *L){ return ures(L, rmdir(upath(L,1))); }
static int u_unlink(lua_State *L){ return ures(L, unlink(upath(L,1))); }
static int u_readlink(lua_State *L){ char b[PATH_MAX]; ssize_t n = readlink(upath(L,1), b, sizeof b); if(n < 0) return uerr(L, errno, 1); lua_pushlstring(L, b, (size_t)n); return 1; }
static int u_realpath(lua_State *L){ char b[PATH_MAX]; if(!realpath(upath(L,1), b)) return uerr(L, errno, 1); lua_pushstring(L,b); return 1; }
static int u_access(lua_State *L){ const char *p = upath(L,1); if(access(p, (int)luaL_checkinteger(L,2))) return uerr(L, errno, 1); lua_pushboolean(L,1); return 1; }
static int u_getcwd(lua_State *L){ char b[PATH_MAX]; if(!getcwd(b, sizeof b)) return uerr(L, errno, 1); lua_pushstring(L,b); return 1; }
static int u_mkdir(lua_State *L){                                         /* như lunix: quyền đúng yêu cầu trừ umask, kể cả setgid/sticky */
    const char *p = upath(L,1); mode_t mask = uumask(), m = umode(L, 2, 0777, 0777 | S_IFDIR) & ~mask;
    return ures(L, mkdir(p, 0700 & m) || chmod(p, m));
}
static int u_mkpath(lua_State *L){
    size_t n; const char *p = upath(L,1); mode_t mask = uumask(), m = umode(L, 2, 0777, 0777 | S_IFDIR) & ~mask, im = umode(L, 3, 0777, 0777 | S_IFDIR) & ~mask;
    char b[PATH_MAX]; struct stat st;
    if(lua_isnoneornil(L,3)) im |= 0300;
    if((n = strlen(p)) >= sizeof b) return uerr(L, ENAMETOOLONG, 0);
    memcpy(b, p, n + 1); while(n > 1 && b[n-1] == '/') b[--n] = 0;
    for(char *q = b; *q;){
        q += strspn(q, "/"); q += strcspn(q, "/");
        char c = *q; *q = 0;
        if(!mkdir(b, 0700 & (c ? im : m))){ if(chmod(b, c ? im : m)) return uerr(L, errno, 0); }
        else { int e = errno; if(stat(b,&st)) return uerr(L, e, 0); if(!S_ISDIR(st.st_mode)) return uerr(L, ENOTDIR, 0); }
        *q = c;
    }
    lua_pushboolean(L,1); return 1;
}
static int u_truncate(lua_State *L){
    const char *p = NULL; int fd = ufd(L,1,&p); lua_Integer n = luaL_optinteger(L,2,0);
    luaL_argcheck(L, n >= 0, 2, "độ dài phải >= 0");
    if(fd >= 0) fflush(((luaL_Stream*)lua_touserdata(L,1))->f);
    return ures(L, fd >= 0 ? ftruncate(fd,(off_t)n) : truncate(p,(off_t)n));
}
static mode_t g_umask; static int g_umask_set;
static int u_umask(lua_State *L){
    mode_t old = uumask();
    if(!lua_isnoneornil(L,1)){ mode_t m = umode(L,1,old,old) & 0777; if(!g_umask_set){ g_umask = old; g_umask_set = 1; } umask(m); }
    lua_pushinteger(L, (lua_Integer)old); return 1;
}
static int u_getmode(lua_State *L){ mode_t cur = umode(L,2,0777,0); lua_pushinteger(L, (lua_Integer)umode(L,1,0777,cur)); return 1; }
#ifdef __APPLE__
#define ST_T(st,x) ((double)(st)->st_##x##timespec.tv_sec + (double)(st)->st_##x##timespec.tv_nsec / 1e9)
#else
#define ST_T(st,x) ((double)(st)->st_##x##tim.tv_sec + (double)(st)->st_##x##tim.tv_nsec / 1e9)
#endif
static const char *const st_names[] = {"dev","ino","mode","nlink","uid","gid","rdev","size","atime","mtime","ctime","blksize","blocks",NULL};
static void st_push(lua_State *L, const struct stat *s, int f){
    switch(f){
    case 0: lua_pushinteger(L,(lua_Integer)s->st_dev); break;    case 1: lua_pushinteger(L,(lua_Integer)s->st_ino); break;
    case 2: lua_pushinteger(L,(lua_Integer)s->st_mode); break;   case 3: lua_pushinteger(L,(lua_Integer)s->st_nlink); break;
    case 4: lua_pushinteger(L,(lua_Integer)s->st_uid); break;    case 5: lua_pushinteger(L,(lua_Integer)s->st_gid); break;
    case 6: lua_pushinteger(L,(lua_Integer)s->st_rdev); break;   case 7: lua_pushinteger(L,(lua_Integer)s->st_size); break;
    case 8: lua_pushnumber(L,ST_T(s,a)); break;                  case 9: lua_pushnumber(L,ST_T(s,m)); break;
    case 10: lua_pushnumber(L,ST_T(s,c)); break;                 case 11: lua_pushinteger(L,(lua_Integer)s->st_blksize); break;
    default: lua_pushinteger(L,(lua_Integer)s->st_blocks); break;
    }
}
static int st_result(lua_State *L, const struct stat *s){
    int top = lua_gettop(L);
    if(lua_isnoneornil(L,2)){ lua_createtable(L,0,13); for(int f = 0; st_names[f]; f++){ st_push(L,s,f); lua_setfield(L,-2,st_names[f]); } return 1; }
    luaL_checkstack(L, top, "quá nhiều trường");
    for(int i = 2; i <= top; i++) st_push(L, s, luaL_checkoption(L,i,NULL,st_names));
    return top - 1;
}
static int u_stat(lua_State *L){ const char *p = NULL; struct stat s; int fd = ufd(L,1,&p); if(fd >= 0 ? fstat(fd,&s) : stat(p,&s)) return uerr(L, errno, 0); return st_result(L,&s); }
static int u_lstat(lua_State *L){ struct stat s; if(lstat(upath(L,1),&s)) return uerr(L, errno, 0); return st_result(L,&s); }
static int u_chdir(lua_State *L){ int e = H->chdir(upath(L,1)); if(e) return uerr(L, e, 0); lua_pushboolean(L,1); return 1; }
static int u_getpid(lua_State *L){ lua_pushinteger(L, getpid()); return 1; }
static int u_getppid(lua_State *L){ lua_pushinteger(L, getppid()); return 1; }
static int u_getuid(lua_State *L){ lua_pushinteger(L, (lua_Integer)getuid()); return 1; }
static int u_geteuid(lua_State *L){ lua_pushinteger(L, (lua_Integer)geteuid()); return 1; }
static int u_getgid(lua_State *L){ lua_pushinteger(L, (lua_Integer)getgid()); return 1; }
static int u_getegid(lua_State *L){ lua_pushinteger(L, (lua_Integer)getegid()); return 1; }
static int u_gettimeofday(lua_State *L){
    struct timeval t; if(gettimeofday(&t, NULL)) return uerr(L, errno, 1);
    if(lua_toboolean(L,1)){ lua_pushinteger(L,(lua_Integer)t.tv_sec); lua_pushinteger(L,(lua_Integer)t.tv_usec); return 2; }
    lua_pushnumber(L, (double)t.tv_sec + (double)t.tv_usec / 1e6); return 1;
}
static int u_clock_gettime(lua_State *L){
    static const char *const ids[] = {"realtime","monotonic",NULL}; struct timespec t; clockid_t id;
    if(lua_type(L,1) == LUA_TNUMBER) id = (clockid_t)luaL_checkinteger(L,1);
    else id = luaL_checkoption(L,1,"realtime",ids) ? CLOCK_MONOTONIC : CLOCK_REALTIME;
    if(clock_gettime(id, &t)) return uerr(L, errno, 1);
    lua_pushnumber(L, (double)t.tv_sec + (double)t.tv_nsec / 1e9); return 1;
}
static int u_strerror(lua_State *L){ lua_pushstring(L, strerror((int)luaL_checkinteger(L,1))); return 1; }
static int u_gethostname(lua_State *L){ char b[256]; if(gethostname(b, sizeof b)) return uerr(L, errno, 1); b[255] = 0; lua_pushstring(L,b); return 1; }
static int u_uname(lua_State *L){
    static const char *const f[] = {"sysname","nodename","release","version","machine",NULL};
    struct utsname u; int top = lua_gettop(L);
    if(uname(&u) < 0) return uerr(L, errno, 1);
    const char *v[] = {u.sysname, u.nodename, u.release, u.version, u.machine};
    if(lua_isnoneornil(L,1)){ lua_createtable(L,0,5); for(int i = 0; i < 5; i++){ lua_pushstring(L,v[i]); lua_setfield(L,-2,f[i]); } return 1; }
    luaL_checkstack(L, top, "quá nhiều trường");
    for(int i = 1; i <= top; i++) lua_pushstring(L, v[luaL_checkoption(L,i,NULL,f)]);
    return top;
}
/* -> mảng {name, flags, family, addr, netmask, prefixlen, broadaddr|dstaddr} (unix.getifaddrs duyệt trên mảng này). */
static int ifa_addr(lua_State *L, const struct sockaddr *a, const char *field){
    char b[INET6_ADDRSTRLEN] = ""; int bits = -1;
    if(!a) return -1;
    const unsigned char *p; int n;
    if(a->sa_family == AF_INET){ p = (const unsigned char*)&((const struct sockaddr_in*)(const void*)a)->sin_addr; n = 4; }
    else if(a->sa_family == AF_INET6){ p = (const unsigned char*)&((const struct sockaddr_in6*)(const void*)a)->sin6_addr; n = 16; }
    else return -1;
    if(!inet_ntop(a->sa_family, p, b, sizeof b)) return -1;
    for(bits = 0; bits < n * 8 && (p[bits/8] >> (7 - bits%8) & 1); bits++){}
    lua_pushstring(L,b); lua_setfield(L,-2,field);
    return bits;
}
static int ifa_gc(lua_State *L){ struct ifaddrs **p = lua_touserdata(L,1); if(*p){ freeifaddrs(*p); *p = NULL; } return 0; }
static int u_ifaddrs(lua_State *L){
    struct ifaddrs **box = (struct ifaddrs**)lua_newuserdatauv(L, sizeof *box, 0); *box = NULL;
    lua_createtable(L,0,1); lua_pushcfunction(L, ifa_gc); lua_setfield(L,-2,"__gc"); lua_setmetatable(L,-2);
    if(getifaddrs(box)) return uerr(L, errno, 1);
    lua_newtable(L); lua_Integer n = 0;
    for(struct ifaddrs *i = *box; i; i = i->ifa_next){
        lua_createtable(L,0,7);
        lua_pushstring(L, i->ifa_name); lua_setfield(L,-2,"name");
        lua_pushinteger(L, (lua_Integer)i->ifa_flags); lua_setfield(L,-2,"flags");
        if(i->ifa_addr){ lua_pushinteger(L, i->ifa_addr->sa_family); lua_setfield(L,-2,"family"); }
        ifa_addr(L, i->ifa_addr, "addr");
        int bits = ifa_addr(L, i->ifa_netmask, "netmask"); if(bits >= 0){ lua_pushinteger(L,bits); lua_setfield(L,-2,"prefixlen"); }
        ifa_addr(L, i->ifa_dstaddr, i->ifa_flags & IFF_BROADCAST ? "broadaddr" : "dstaddr");
        lua_rawseti(L,-2,++n);
    }
    freeifaddrs(*box); *box = NULL;
    return 1;
}
static const struct { const char *n; lua_Integer v; } u_consts[] = {
#define C(x) {#x, x},
    C(R_OK) C(W_OK) C(X_OK) C(F_OK) C(CLOCK_REALTIME) C(CLOCK_MONOTONIC) C(AF_UNSPEC) C(AF_UNIX) C(AF_INET) C(AF_INET6)
    C(S_IFMT) C(S_IFREG) C(S_IFDIR) C(S_IFLNK) C(S_IFIFO) C(S_IFSOCK) C(S_IFCHR) C(S_IFBLK) C(S_ISUID) C(S_ISGID) C(S_ISVTX)
    C(S_IRWXU) C(S_IRUSR) C(S_IWUSR) C(S_IXUSR) C(S_IRWXG) C(S_IRGRP) C(S_IWGRP) C(S_IXGRP) C(S_IRWXO) C(S_IROTH) C(S_IWOTH) C(S_IXOTH)
    C(IFF_UP) C(IFF_BROADCAST) C(IFF_LOOPBACK) C(IFF_POINTOPOINT) C(IFF_RUNNING) C(IFF_MULTICAST)
    C(EPERM) C(ENOENT) C(EINTR) C(EIO) C(EBADF) C(EAGAIN) C(ENOMEM) C(EACCES) C(EBUSY) C(EEXIST) C(EXDEV) C(ENOTDIR) C(EISDIR) C(EINVAL) C(EMFILE)
    C(EFBIG) C(ENOSPC) C(EROFS) C(EMLINK) C(EPIPE) C(ERANGE) C(ENAMETOOLONG) C(ENOTEMPTY) C(ELOOP) C(ENOTSUP) C(ETIMEDOUT) C(ECONNREFUSED)
#undef C
    {NULL, 0}};
static const luaL_Reg unix_fns[] = {{"access",u_access},{"chdir",u_chdir},{"chmod",u_chmod},{"chown",u_chown},{"clock_gettime",u_clock_gettime},{"fchmod",u_chmod},
    {"fchown",u_chown},{"fstat",u_stat},{"getcwd",u_getcwd},{"getegid",u_getegid},{"geteuid",u_geteuid},{"getgid",u_getgid},{"gethostname",u_gethostname},
    {"getmode",u_getmode},{"getpid",u_getpid},{"getppid",u_getppid},{"gettimeofday",u_gettimeofday},{"getuid",u_getuid},{"lchown",u_lchown},{"link",u_link},
    {"lstat",u_lstat},{"mkdir",u_mkdir},{"mkpath",u_mkpath},{"readlink",u_readlink},{"realpath",u_realpath},{"rename",u_rename},{"rmdir",u_rmdir},
    {"stat",u_stat},{"strerror",u_strerror},{"symlink",u_symlink},{"truncate",u_truncate},{"umask",u_umask},{"uname",u_uname},{"unlink",u_unlink},{NULL,NULL}};

/* ---------------- nạp module ---------------- */
static void ext_class(lua_State *L, const char *mt, const luaL_Reg *fns){
    if(luaL_newmetatable(L, mt)){ luaL_setfuncs(L, fns, 0); lua_pushvalue(L,-1); lua_setfield(L,-2,"__index"); lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable"); }
    lua_pop(L,1);
}
/* Bảng hàm nội bộ dùng chung cho openssl/unix (không lộ cho script). */
extern void moc_openssl_pk(lua_State *L);                                  /* openssl_pk.c: keys, big numbers, certificates; pushes nil without mbedTLS */
static void ext_natives(lua_State *L){
    static const char key = 0;
    static const luaL_Reg fns[] = {{"hash",l_hash_new},{"aes",l_aes_new},{"ifaddrs",u_ifaddrs},{NULL,NULL}};
    static const luaL_Reg hash_m[] = {{"update",l_hash_update},{"final",l_hash_final},{"reset",l_hash_reset},{"clone",l_hash_clone},{NULL,NULL}};
    static const luaL_Reg aes_m[] = {{"init",l_aes_init},{"update",l_aes_update},{"final",l_aes_final},{"padding",l_aes_padding},{"ivlen",l_aes_ivlen},{"get_tag",l_aes_get_tag},
        {"set_tag",l_aes_set_tag},{"__gc",l_aes_gc},{NULL,NULL}};
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &key) == LUA_TTABLE) return;
    lua_pop(L,1);
    ext_class(L, HASH_MT, hash_m); ext_class(L, AES_MT, aes_m);
    lua_newtable(L); luaL_setfuncs(L, H->natives, 0); luaL_setfuncs(L, fns, 0);
    moc_openssl_pk(L); lua_setfield(L,-2,"pk");
    luaL_newlib(L, unix_fns);
    for(int i = 0; u_consts[i].n; i++){ lua_pushinteger(L, u_consts[i].v); lua_setfield(L,-2,u_consts[i].n); }
    lua_setfield(L,-2,"unix");
    lua_createtable(L, 6, 0);
    for(int i = 0; i < (int)(sizeof hash_algs / sizeof *hash_algs); i++){ lua_createtable(L,0,3); lua_pushstring(L,hash_algs[i].name); lua_setfield(L,-2,"name"); lua_pushinteger(L,hash_algs[i].size); lua_setfield(L,-2,"size");
        lua_pushinteger(L,hash_algs[i].block); lua_setfield(L,-2,"block"); lua_rawseti(L,-2,i+1); }
    lua_setfield(L,-2,"hashes");
    lua_pushvalue(L,-1); lua_rawsetp(L, LUA_REGISTRYINDEX, &key);
}
extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */
static void ext_load(lua_State *L, const MocLuaModule *m){ if(moc_chunk_load(L, (const char*)m->data, m->size, m->chunk)) lua_error(L); }
static int ext_own(lua_State *L){                                          /* module tự viết: hàm(tên, bảng nội bộ) */
    const MocLuaModule *m = lua_touserdata(L, lua_upvalueindex(1));
    lua_settop(L,1); ext_load(L, m); lua_pushvalue(L,1); ext_natives(L); lua_call(L,2,1); return 1;
}
#define SOCKET_OFF "require('%s'): socket mạng cho script đang tắt — bật \"Cho script dùng socket mạng (LuaSocket)\" trong Cài đặt > Tự động hóa rồi chạy lại"
static int stub_require(lua_State *L){                                     /* socket.url chỉ cần một bảng "socket" để gắn mình vào */
    if(lua_type(L,1) == LUA_TSTRING && !strcmp(lua_tostring(L,1), "socket")){ lua_newtable(L); return 1; }
    lua_getglobal(L,"require"); lua_insert(L,1); lua_call(L, lua_gettop(L) - 1, LUA_MULTRET); return lua_gettop(L);
}
static int ext_socket_lua(lua_State *L){                                   /* tệp Lua nguyên bản của LuaSocket */
    const MocLuaModule *m = lua_touserdata(L, lua_upvalueindex(1));
    int pure = !strcmp(m->name,"ltn12") || !strcmp(m->name,"mime"), url = !strcmp(m->name,"socket.url"), on = H->sockets_on() && luaopen_socket_core;
    lua_settop(L,2);
    if(!pure && !url && !H->sockets_on()) return luaL_error(L, SOCKET_OFF, m->name);
    ext_load(L, m);
    if(url && !on){
        lua_createtable(L,0,1); lua_pushcfunction(L, stub_require); lua_setfield(L,-2,"require");
        lua_createtable(L,0,1); lua_pushglobaltable(L); lua_setfield(L,-2,"__index"); lua_setmetatable(L,-2);
        lua_setupvalue(L,-2,1);
    }
    lua_pushvalue(L,1); lua_pushvalue(L,2); lua_call(L,2,1); return 1;
}
static int ext_socket_core(lua_State *L){
    if(!H->sockets_on()) return luaL_error(L, SOCKET_OFF, "socket.core");
    if(!luaopen_socket_core || !moc_luasocket_set_stop) return luaL_error(L, "require('socket.core'): bản dựng này không có LuaSocket");
    moc_luasocket_set_stop(H->stopping);
    return H->open_socket(L);
}
static int ext_mime_core(lua_State *L){
    if(!luaopen_mime_core) return luaL_error(L, "require('mime.core'): bản dựng này không có LuaSocket");
    return luaopen_mime_core(L);
}
extern int moc_sqlite_vfs(void), moc_sqlite_uri(const char *path, int write, char *out, size_t cap);        /* sqlite_root.c */
static int ext_sqlite_open(lua_State *L){                                /* maps hard-coded original paths */
    char b[MOC_PATH_MAX]; int n = lua_gettop(L);
    if(lua_type(L,1) == LUA_TSTRING){
        const char *p = moc_path_map(lua_tostring(L,1), b); lua_Integer flags = lua_isnoneornil(L,2) ? 6 : lua_tointeger(L,2); char uri[3 * MOC_PATH_MAX];      /* 6: read, write, create */
        if(p == b){ lua_pushstring(L,p); lua_replace(L,1); }
        if(!(flags & 0x40) && moc_sqlite_uri(p, (flags & 2) != 0, uri, sizeof uri)){                 /* only root may write it: sqlite_root.c. 0x40: SQLITE_OPEN_URI */
            lua_settop(L, n < 2 ? 2 : n); n = lua_gettop(L); lua_pushstring(L,uri); lua_replace(L,1); lua_pushinteger(L, flags | 0x40); lua_replace(L,2);
        }
    }
    lua_pushvalue(L, lua_upvalueindex(1)); lua_insert(L,1); lua_call(L, n, LUA_MULTRET); return lua_gettop(L);
}
static int ext_sqlite(lua_State *L){
    static const char key = 0;
    if(!luaopen_lsqlite3 || !moc_lsqlite_set_host) return luaL_error(L, "require('sqlite3'): bản dựng này không có lsqlite3");
    if(lua_rawgetp(L, LUA_REGISTRYINDEX, &key) == LUA_TTABLE) return 1;    /* 'sqlite3' và 'lsqlite3' là một bảng */
    moc_lsqlite_set_host(H->stopping, H->check); if(moc_sqlite_vfs()){ /* an older SQLite: only databases the app may write */ }
    lua_pushcfunction(L, luaopen_lsqlite3); lua_call(L,0,1);
    lua_getfield(L,-1,"open"); lua_pushcclosure(L, ext_sqlite_open, 1); lua_setfield(L,-2,"open");
    lua_pushvalue(L,-1); lua_rawsetp(L, LUA_REGISTRYINDEX, &key); return 1;
}
static int ext_no_tls(lua_State *L){ return luaL_error(L, "require('%s'): LuaSec (TLS cho LuaSocket) chưa có trong XtouchPR — dùng http.get/http.post hoặc lcurl cho https", luaL_optstring(L,1,"ssl")); }
static int ext_iconv(lua_State *L){
    if(!luaopen_iconv) return luaL_error(L, "require('iconv'): bản dựng này không có lua-iconv");
    return luaopen_iconv(L);
}
static int ext_lcurl(lua_State *L){                                        /* lcurl, lcurl.safe, curl, curl.safe; cURL is Lua on top (third_party/lua-curl/lua) */
    size_t n; const char *name = luaL_checklstring(L, 1, &n); int safe = n > 5 && !strcmp(name + n - 5, ".safe");
    if(!luaopen_lcurl || !luaopen_lcurl_safe || !moc_lcurl_set_host) return luaL_error(L, "require('%s'): bản dựng này không có libcurl", name);
    moc_lcurl_set_host(H->stopping, H->check); lua_settop(L,0); return safe ? luaopen_lcurl_safe(L) : luaopen_lcurl(L);
}
static int ext_openssl(lua_State *L){
    moc_lossl_set_host(H->stopping, H->check); if(moc_luasocket_set_stop) moc_luasocket_set_stop(H->stopping);      /* bio.connect finds names through moc_getaddrinfo of LuaSocket */
    lua_settop(L,0); return luaopen_openssl(L);
}
void moc_extlibs_register(lua_State *L, const MocExtHost *host){
    static const luaL_Reg c[] = {{"socket.core",ext_socket_core},{"mime.core",ext_mime_core},{"sqlite3",ext_sqlite},{"lsqlite3",ext_sqlite},{"iconv",ext_iconv},{"lcurl",ext_lcurl},{"lcurl.safe",ext_lcurl},{"curl",ext_lcurl},{"curl.safe",ext_lcurl},{NULL,NULL}};
    static const char *const tls[] = {"ssl", "ssl.https"};
    H = host;
    for(const MocLuaModule *m = MOC_LUASOCKET_LUA; m->name; m++){ lua_pushlightuserdata(L,(void*)(uintptr_t)m); lua_pushcclosure(L, ext_socket_lua, 1); lua_setfield(L,-2,m->name); }
    for(const MocLuaModule *m = MOC_EXTLIBS_LUA; m->name; m++){ lua_pushlightuserdata(L,(void*)(uintptr_t)m); lua_pushcclosure(L, ext_own, 1); lua_setfield(L,-2,m->name); }
    if(luaopen_openssl && moc_lossl_set_host){ lua_pushcfunction(L, ext_openssl); lua_setfield(L,-2,"openssl"); }
    luaL_setfuncs(L, c, 0);
    for(size_t i = 0; i < sizeof tls / sizeof *tls; i++){ if(lua_getfield(L,-1,tls[i]) == LUA_TNIL){ lua_pushcfunction(L, ext_no_tls); lua_setfield(L,-3,tls[i]); } lua_pop(L,1); }     /* Lua/compat/net.lua registers LuaSec first */
}
void moc_extlibs_end(void){
    if(moc_luasocket_set_stop) moc_luasocket_set_stop(NULL);
    if(moc_lsqlite_set_host) moc_lsqlite_set_host(NULL, NULL);
    if(moc_lcurl_set_host) moc_lcurl_set_host(NULL, NULL);
    if(moc_lossl_set_host) moc_lossl_set_host(NULL, NULL);
    if(g_umask_set){ umask(g_umask); g_umask_set = 0; }
}
