/* Only for builds without OpenSSL, see openssl.lua. Keys, big numbers and certificates for openssl.lua, over the vendored mbedTLS (third_party/mbedtls). Own code. The natives are plain: DER and big-endian strings in and out; names, defaults and PEM are Lua.
   Failure: nil, text, code. Without mbedTLS in the build moc_openssl_pk pushes nil and openssl.lua says so. */
#define _DEFAULT_SOURCE 1
#include "lua.h"
#include "lauxlib.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
void moc_openssl_pk(lua_State *L);
#if defined(__has_include)
#if __has_include(<mbedtls/pk.h>)
#define HAVE_MBED 1
#endif
#endif
#ifndef HAVE_MBED
void moc_openssl_pk(lua_State *L){ lua_pushnil(L); }
#else
#include <mbedtls/ecdsa.h>
#include <mbedtls/ecp.h>
#include <mbedtls/error.h>
#include <mbedtls/md.h>
#include <mbedtls/oid.h>
#include <mbedtls/pk.h>
#include <mbedtls/platform_util.h>
#include <mbedtls/rsa.h>
#include <mbedtls/x509_crt.h>
extern void moc_host_random(unsigned char *buf, size_t n);
extern int moc_host_should_stop(void) __attribute__((weak));
extern void moc_lua_poll(lua_State *L);

static int rng(void *unused, unsigned char *b, size_t n){ (void)unused; if(moc_host_should_stop && moc_host_should_stop()) return MBEDTLS_ERR_ERROR_GENERIC_ERROR; moc_host_random(b, n); return 0; }      /* asked again and again while primes are searched: Stop ends the search */
static int bad(lua_State *L, int e){
    char text[160]; moc_lua_poll(L); mbedtls_strerror(e, text, sizeof text); lua_pushnil(L); lua_pushstring(L, text); lua_pushinteger(L, -e); return 3;
}
#define KEY "moc.openssl.key"
#define CRT "moc.openssl.crt"
#define MPI "moc.openssl.mpi"
static mbedtls_pk_context *key_new(lua_State *L){ mbedtls_pk_context *k = lua_newuserdatauv(L, sizeof *k, 0); mbedtls_pk_init(k); luaL_setmetatable(L, KEY); return k; }
static mbedtls_pk_context *key_at(lua_State *L, int i){ return luaL_checkudata(L, i, KEY); }
static int key_gc(lua_State *L){ mbedtls_pk_context *k = key_at(L,1); mbedtls_pk_free(k); mbedtls_pk_init(k); return 0; }
static mbedtls_mpi *mpi_new(lua_State *L){ mbedtls_mpi *m = lua_newuserdatauv(L, sizeof *m, 0); mbedtls_mpi_init(m); luaL_setmetatable(L, MPI); return m; }
static mbedtls_mpi *mpi_at(lua_State *L, int i){ return luaL_checkudata(L, i, MPI); }
static int mpi_gc(lua_State *L){ mbedtls_mpi_free(mpi_at(L,1)); return 0; }
static int is_private(const mbedtls_pk_context *k){
    if(mbedtls_pk_get_type(k) == MBEDTLS_PK_RSA) return mbedtls_rsa_check_privkey(mbedtls_pk_rsa(*k)) == 0;
    const mbedtls_ecp_keypair *e = mbedtls_pk_ec(*k); return e && mbedtls_mpi_cmp_int(&e->MBEDTLS_PRIVATE(d), 0) != 0;
}

/* read(text or DER, private[, password]) */
static int l_read(lua_State *L){
    size_t n, pn = 0; const char *s = luaL_checklstring(L,1,&n); int priv = lua_toboolean(L,2); const char *pw = luaL_optlstring(L,3,NULL,&pn);
    if(strstr(s,"-----BEGIN ")) n++;                                         /* PEM: with its final zero */
    mbedtls_pk_context *k = key_new(L);
    int e = priv ? mbedtls_pk_parse_key(k, (const unsigned char*)s, n, (const unsigned char*)pw, pn, rng, NULL) : mbedtls_pk_parse_public_key(k, (const unsigned char*)s, n);
    return e ? bad(L,e) : 1;
}
static const struct { const char *name; mbedtls_ecp_group_id id; } CURVES[] = {{"prime256v1",MBEDTLS_ECP_DP_SECP256R1},{"secp256r1",MBEDTLS_ECP_DP_SECP256R1},{"P-256",MBEDTLS_ECP_DP_SECP256R1},{"prime192v1",MBEDTLS_ECP_DP_SECP192R1},{"P-192",MBEDTLS_ECP_DP_SECP192R1},
    {"secp224r1",MBEDTLS_ECP_DP_SECP224R1},{"P-224",MBEDTLS_ECP_DP_SECP224R1},{"secp384r1",MBEDTLS_ECP_DP_SECP384R1},{"P-384",MBEDTLS_ECP_DP_SECP384R1},{"secp521r1",MBEDTLS_ECP_DP_SECP521R1},{"P-521",MBEDTLS_ECP_DP_SECP521R1},{"secp256k1",MBEDTLS_ECP_DP_SECP256K1},
    {"secp192k1",MBEDTLS_ECP_DP_SECP192K1},{"secp224k1",MBEDTLS_ECP_DP_SECP224K1},{"brainpoolP256r1",MBEDTLS_ECP_DP_BP256R1},{"brainpoolP384r1",MBEDTLS_ECP_DP_BP384R1},{"brainpoolP512r1",MBEDTLS_ECP_DP_BP512R1}};
static int l_generate(lua_State *L){                                       /* ("rsa", bits, e) | ("ec", curve) */
    const char *kind = luaL_checkstring(L,1); int e;
    if(!strcmp(kind,"rsa")){
        lua_Integer bits = luaL_checkinteger(L,2), ex = luaL_checkinteger(L,3); luaL_argcheck(L, bits >= 512 && bits <= 8192, 2, "512..8192 bits"); luaL_argcheck(L, ex >= 3 && ex <= INT32_MAX && (ex & 1), 3, "odd number expected");
        mbedtls_pk_context *k = key_new(L);
        if(!(e = mbedtls_pk_setup(k, mbedtls_pk_info_from_type(MBEDTLS_PK_RSA)))) e = mbedtls_rsa_gen_key(mbedtls_pk_rsa(*k), rng, NULL, (unsigned)bits, (int)ex);
        return e ? bad(L,e) : 1;
    }
    const char *curve = luaL_checkstring(L,2); size_t i = 0; while(i < sizeof CURVES / sizeof *CURVES && strcmp(CURVES[i].name,curve)) i++;
    luaL_argcheck(L, i < sizeof CURVES / sizeof *CURVES, 2, "unknown curve");
    mbedtls_pk_context *k = key_new(L);
    if(!(e = mbedtls_pk_setup(k, mbedtls_pk_info_from_type(MBEDTLS_PK_ECKEY)))) e = mbedtls_ecp_gen_key(CURVES[i].id, mbedtls_pk_ec(*k), rng, NULL);
    return e ? bad(L,e) : 1;
}
static int l_info(lua_State *L){                                           /* key -> "rsa"|"ec", bits, longest result in bytes, private?, curve */
    mbedtls_pk_context *k = key_at(L,1); int rsa = mbedtls_pk_get_type(k) == MBEDTLS_PK_RSA; size_t bits = mbedtls_pk_get_bitlen(k), part = (bits + 7) / 8 + 3, body = 2 * part;
    lua_pushstring(L, rsa ? "rsa" : "ec"); lua_pushinteger(L,(lua_Integer)bits); lua_pushinteger(L,(lua_Integer)(rsa ? mbedtls_pk_get_len(k) : body + (body > 127 ? 3 : 2))); lua_pushboolean(L, is_private(k)); if(rsa) return 4;      /* EC: the longest DER signature */
    mbedtls_ecp_group_id id = mbedtls_ecp_keypair_get_group_id(mbedtls_pk_ec(*k)); size_t i = 0; while(i < sizeof CURVES / sizeof *CURVES && CURVES[i].id != id) i++;
    lua_pushstring(L, i < sizeof CURVES / sizeof *CURVES ? CURVES[i].name : "?"); return 5;
}
static int l_der(lua_State *L){                                            /* (key, "private" = PKCS#1/SEC1 | "public" = SubjectPublicKeyInfo | "rsapublic" = PKCS#1) */
    mbedtls_pk_context *k = key_at(L,1); const char *what = luaL_checkstring(L,2); enum { ROOM = 8192 }; unsigned char *b = lua_newuserdatauv(L, ROOM, 0), *p = b + ROOM;
    if(*what == 'p' && what[1] == 'r' && !is_private(k)) return bad(L, MBEDTLS_ERR_PK_TYPE_MISMATCH);
    int n = !strcmp(what,"private") ? mbedtls_pk_write_key_der(k, b, ROOM) : !strcmp(what,"public") ? mbedtls_pk_write_pubkey_der(k, b, ROOM) : mbedtls_pk_write_pubkey(&p, b, k);
    if(n < 0) return bad(L,n);
    lua_pushlstring(L, (char*)b + ROOM - n, (size_t)n); mbedtls_platform_zeroize(b, ROOM); return 1;
}
static mbedtls_rsa_context *rsa_at(lua_State *L, int i){ mbedtls_pk_context *k = key_at(L,i); luaL_argcheck(L, mbedtls_pk_get_type(k) == MBEDTLS_PK_RSA, i, "EVP_PKEY must be of type RSA or RSA2"); return mbedtls_pk_rsa(*k); }
/* numbers(key) -> {n=, e=, d=, p=, q=, dmp1=, dmq1=, iqmp=} as big numbers; the private ones only when they are there */
static int l_numbers(lua_State *L){
    mbedtls_rsa_context *r = rsa_at(L,1); int priv = mbedtls_rsa_check_privkey(r) == 0; static const char *const NAMES[] = {"n","e","d","p","q","dmp1","dmq1","iqmp"}; mbedtls_mpi *m[8]; lua_settop(L,1); lua_newtable(L);
    for(int i = 0; i < (priv ? 8 : 2); i++){ m[i] = mpi_new(L); lua_setfield(L,2,NAMES[i]); }
    int e = mbedtls_rsa_export(r, m[0], priv ? m[3] : NULL, priv ? m[4] : NULL, priv ? m[2] : NULL, m[1]); if(!e && priv) e = mbedtls_rsa_export_crt(r, m[5], m[6], m[7]);
    return e ? bad(L,e) : 1;
}
static int l_from_numbers(lua_State *L){                                   /* (n, e[, d[, p, q]]) */
    mbedtls_mpi *v[5]; for(int i = 0; i < 5; i++) v[i] = lua_isnoneornil(L,i+1) ? NULL : mpi_at(L,i+1);
    luaL_argcheck(L, v[0], 1, "modulus expected"); luaL_argcheck(L, v[1], 2, "exponent expected");
    mbedtls_pk_context *k = key_new(L); int e = mbedtls_pk_setup(k, mbedtls_pk_info_from_type(MBEDTLS_PK_RSA)); mbedtls_rsa_context *r = mbedtls_pk_rsa(*k);
    if(!e) e = mbedtls_rsa_import(r, v[0], v[3], v[4], v[2], v[1]);
    if(!e) e = mbedtls_rsa_complete(r);
    if(!e) e = v[2] || v[3] ? mbedtls_rsa_check_privkey(r) : mbedtls_rsa_check_pubkey(r);
    return e ? bad(L,e) : 1;
}
enum { PKCS1, OAEP, RAW };
static const char *const PADS[] = {"pkcs1","oaep","no",NULL};
/* crypt(key, data, padding, "encrypt"|"decrypt", with the private key?) */
static int l_crypt(lua_State *L){
    mbedtls_rsa_context *r = rsa_at(L,1); size_t n, k = mbedtls_rsa_get_len(r), out = 0; const unsigned char *d = (const unsigned char*)luaL_checklstring(L,2,&n); int pad = luaL_checkoption(L,3,"pkcs1",PADS), enc = *luaL_checkstring(L,4) == 'e', priv = lua_toboolean(L,5), e = 0;
    unsigned char *b = lua_newuserdatauv(L, k + 1, 0), *t = lua_newuserdatauv(L, k + 1, 0);
    if(priv && mbedtls_rsa_check_privkey(r)) return bad(L, MBEDTLS_ERR_PK_TYPE_MISMATCH);
    if((enc && pad == RAW && n != k) || (!enc && n != k) || n > k) return bad(L, MBEDTLS_ERR_RSA_BAD_INPUT_DATA);
    if(enc && !priv && pad != RAW){
        mbedtls_rsa_set_padding(r, pad == OAEP ? MBEDTLS_RSA_PKCS_V21 : MBEDTLS_RSA_PKCS_V15, pad == OAEP ? MBEDTLS_MD_SHA1 : MBEDTLS_MD_NONE);
        e = pad == OAEP ? mbedtls_rsa_rsaes_oaep_encrypt(r, rng, NULL, (const unsigned char*)"", 0, n, d, b) : mbedtls_rsa_rsaes_pkcs1_v15_encrypt(r, rng, NULL, n, d, b); out = k;
    } else if(!enc && priv && pad != RAW){
        mbedtls_rsa_set_padding(r, pad == OAEP ? MBEDTLS_RSA_PKCS_V21 : MBEDTLS_RSA_PKCS_V15, pad == OAEP ? MBEDTLS_MD_SHA1 : MBEDTLS_MD_NONE);
        e = pad == OAEP ? mbedtls_rsa_rsaes_oaep_decrypt(r, rng, NULL, (const unsigned char*)"", 0, &out, d, b, k) : mbedtls_rsa_rsaes_pkcs1_v15_decrypt(r, rng, NULL, &out, d, b, k);
    } else {                                                               /* the other way round (a signature without a digest), or no padding */
        if(pad == OAEP) return bad(L, MBEDTLS_ERR_RSA_INVALID_PADDING);
        if(enc && pad == PKCS1){ if(n + 11 > k) return bad(L, MBEDTLS_ERR_RSA_BAD_INPUT_DATA); memset(t, 0xff, k); t[0] = 0; t[1] = 1; t[k-n-1] = 0; memcpy(t + k - n, d, n); } else memcpy(t, d, k);
        e = priv ? mbedtls_rsa_private(r, rng, NULL, t, b) : mbedtls_rsa_public(r, t, b); out = k;
        if(!e && !enc && pad == PKCS1){ size_t i = 2; while(i < k && b[i] == 0xff) i++; if(b[0] || b[1] != 1 || i < 10 || i >= k || b[i]) return bad(L, MBEDTLS_ERR_RSA_INVALID_PADDING); memmove(b, b + i + 1, k - i - 1); out = k - i - 1; }
    }
    if(e) return bad(L,e);
    lua_pushlstring(L, (char*)b, out); mbedtls_platform_zeroize(b, k); return 1;
}
static mbedtls_md_type_t md_type(lua_State *L, int i){ const char *s = luaL_checkstring(L,i); const mbedtls_md_info_t *m = mbedtls_md_info_from_string(!strcmp(s,"md5") ? "MD5" : !strcmp(s,"sha1") ? "SHA1" : !strcmp(s,"sha224") ? "SHA224" : !strcmp(s,"sha256") ? "SHA256" : !strcmp(s,"sha384") ? "SHA384" : "SHA512"); return m ? mbedtls_md_get_type(m) : MBEDTLS_MD_NONE; }
static int l_sign(lua_State *L){                                           /* (key, digest, name of the digest) -> PKCS#1 v1.5 or DER signature */
    mbedtls_pk_context *k = key_at(L,1); size_t n, out = 0; const unsigned char *h = (const unsigned char*)luaL_checklstring(L,2,&n); mbedtls_md_type_t t = md_type(L,3); unsigned char b[MBEDTLS_PK_SIGNATURE_MAX_SIZE];
    if(!is_private(k)) return bad(L, MBEDTLS_ERR_PK_TYPE_MISMATCH);
    if(mbedtls_pk_get_type(k) == MBEDTLS_PK_RSA) mbedtls_rsa_set_padding(mbedtls_pk_rsa(*k), MBEDTLS_RSA_PKCS_V15, MBEDTLS_MD_NONE);
    int e = mbedtls_pk_sign(k, t, h, n, b, sizeof b, &out, rng, NULL); if(e) return bad(L,e);
    lua_pushlstring(L, (char*)b, out); return 1;
}
static int l_verify(lua_State *L){                                         /* (key, digest, name, signature) -> boolean */
    mbedtls_pk_context *k = key_at(L,1); size_t n, sn; const unsigned char *h = (const unsigned char*)luaL_checklstring(L,2,&n); mbedtls_md_type_t t = md_type(L,3); const unsigned char *s = (const unsigned char*)luaL_checklstring(L,4,&sn);
    if(mbedtls_pk_get_type(k) == MBEDTLS_PK_RSA) mbedtls_rsa_set_padding(mbedtls_pk_rsa(*k), MBEDTLS_RSA_PKCS_V15, MBEDTLS_MD_NONE);
    lua_pushboolean(L, mbedtls_pk_verify(k, t, h, n, s, sn) == 0); return 1;
}
static int l_same(lua_State *L){ lua_pushboolean(L, mbedtls_pk_check_pair(key_at(L,1), key_at(L,2), rng, NULL) == 0); return 1; }      /* (public, private) */

/* ---------- big numbers ---------- */
static int m_new(lua_State *L){                                            /* (text, base) | (bytes, 256) */
    size_t n; const char *s = luaL_checklstring(L,1,&n); lua_Integer base = luaL_checkinteger(L,2); mbedtls_mpi *m = mpi_new(L);
    luaL_argcheck(L, base == 256 ? n <= 8192 : (base == 10 || base == 16) && n <= 16384, 1, "number too long");
    int e = base == 256 ? mbedtls_mpi_read_binary(m, (const unsigned char*)s, n) : mbedtls_mpi_read_string(m, (int)base, s); return e ? bad(L,e) : 1;
}
static int m_text(lua_State *L){                                           /* (number, 10|16|256) */
    mbedtls_mpi *m = mpi_at(L,1); lua_Integer base = luaL_checkinteger(L,2); size_t n = 0; int e;
    if(base == 256){ n = mbedtls_mpi_size(m); unsigned char *b = lua_newuserdatauv(L, n + 1, 0); if((e = mbedtls_mpi_write_binary(m, b, n))) return bad(L,e); lua_pushlstring(L, (char*)b, n); return 1; }
    luaL_argcheck(L, base == 10 || base == 16, 2, "base");
    mbedtls_mpi_write_string(m, (int)base, NULL, 0, &n); char *b = lua_newuserdatauv(L, n + 1, 0); if((e = mbedtls_mpi_write_string(m, (int)base, b, n + 1, &n))) return bad(L,e);
    lua_pushlstring(L, b, n ? n - 1 : 0); return 1;
}
static int m_op(lua_State *L){                                             /* (name, a[, b[, c]]) -> number[, number] */
    static const char *const OPS[] = {"add","sub","mul","div","mod","gcd","invmod","powmod","neg","shl","shr","prime","copy",NULL};
    int op = luaL_checkoption(L,1,NULL,OPS), e = 0; lua_Integer by = 0; mbedtls_mpi *a = NULL, *b = NULL, *c = NULL, *r;
    if(op == 11){ by = luaL_checkinteger(L,2); luaL_argcheck(L, by >= 3 && by <= 4096, 2, "3..4096 bits"); } else a = mpi_at(L,2);
    if(op <= 7) b = mpi_at(L,3); else if(op == 9 || op == 10){ by = luaL_checkinteger(L,3); luaL_argcheck(L, by >= 0 && by <= 65536, 3, "0..65536"); }
    if(op == 7) c = mpi_at(L,4);
    r = mpi_new(L);
    switch(op){
    case 0: e = mbedtls_mpi_add_mpi(r,a,b); break; case 1: e = mbedtls_mpi_sub_mpi(r,a,b); break; case 2: e = mbedtls_mpi_mul_mpi(r,a,b); break;
    case 3: { mbedtls_mpi *q = mpi_new(L); e = mbedtls_mpi_div_mpi(r,q,a,b); if(!e) return 2; break; }
    case 4: { mbedtls_mpi *q = mpi_new(L); e = mbedtls_mpi_div_mpi(q,r,a,b); lua_pop(L,1); break; }      /* sign of the dividend, as OpenSSL */
    case 5: e = mbedtls_mpi_gcd(r,a,b); break; case 6: e = mbedtls_mpi_inv_mod(r,a,b); break; case 7: e = mbedtls_mpi_exp_mod(r,a,b,c,NULL); break;
    case 8: e = mbedtls_mpi_copy(r,a); if(!e) e = mbedtls_mpi_sub_mpi(r,mpi_new(L),a); if(!e) lua_pop(L,1); break;
    case 9: e = mbedtls_mpi_copy(r,a); if(!e) e = mbedtls_mpi_shift_l(r,(size_t)by); break; case 10: e = mbedtls_mpi_copy(r,a); if(!e) e = mbedtls_mpi_shift_r(r,(size_t)by); break;
    case 11: e = mbedtls_mpi_gen_prime(r,(size_t)by,0,rng,NULL); break; default: e = mbedtls_mpi_copy(r,a);
    }
    return e ? bad(L,e) : 1;
}
static int m_cmp(lua_State *L){ lua_pushinteger(L, mbedtls_mpi_cmp_mpi(mpi_at(L,1), mpi_at(L,2))); return 1; }
static int m_bits(lua_State *L){ mbedtls_mpi *m = mpi_at(L,1); lua_pushinteger(L,(lua_Integer)mbedtls_mpi_bitlen(m)); lua_pushboolean(L, mbedtls_mpi_cmp_int(m,0) < 0); lua_pushboolean(L, mbedtls_mpi_get_bit(m,0)); return 3; }      /* bits, negative?, odd? */
static int m_prime(lua_State *L){ lua_pushboolean(L, mbedtls_mpi_is_prime_ext(mpi_at(L,1), 40, rng, NULL) == 0); moc_lua_poll(L); return 1; }

/* ---------- certificates ---------- */
static mbedtls_x509_crt *crt_at(lua_State *L, int i){ return luaL_checkudata(L,i,CRT); }
static int crt_gc(lua_State *L){ mbedtls_x509_crt *c = crt_at(L,1); mbedtls_x509_crt_free(c); mbedtls_x509_crt_init(c); return 0; }
static int c_read(lua_State *L){                                           /* text (every certificate in it) or DER */
    size_t n; const char *s = luaL_checklstring(L,1,&n); if(strstr(s,"-----BEGIN ")) n++;
    mbedtls_x509_crt *c = lua_newuserdatauv(L, sizeof *c, 0); mbedtls_x509_crt_init(c); luaL_setmetatable(L, CRT);
    int e = mbedtls_x509_crt_parse(c, (const unsigned char*)s, n); if(e > 0) e = MBEDTLS_ERR_X509_CERT_UNKNOWN_FORMAT;
    return e ? bad(L,e) : 1;
}
static void put_time(lua_State *L, const mbedtls_x509_time *t, const char *name){ int v[6] = {t->year,t->mon,t->day,t->hour,t->min,t->sec}; lua_createtable(L,6,0); for(int i = 0; i < 6; i++){ lua_pushinteger(L,v[i]); lua_rawseti(L,-2,i+1); } lua_setfield(L,-2,name); }
static void put_name(lua_State *L, const mbedtls_x509_name *x, const char *field){      /* list of {short name, value} */
    lua_newtable(L); int i = 0;
    for(; x; x = x->next){ const char *s = NULL; if(!x->oid.p) continue; if(mbedtls_oid_get_attr_short_name(&x->oid, &s)) s = "?"; lua_createtable(L,2,0); lua_pushstring(L,s); lua_rawseti(L,-2,1); lua_pushlstring(L,(const char*)x->val.p,x->val.len); lua_rawseti(L,-2,2); lua_rawseti(L,-2,++i); }
    lua_setfield(L,-2,field);
}
static int c_info(lua_State *L){
    const mbedtls_x509_crt *c = crt_at(L,1); lua_newtable(L); const char *s = NULL;
    lua_pushinteger(L,c->version); lua_setfield(L,-2,"version"); lua_pushlstring(L,(const char*)c->serial.p,c->serial.len); lua_setfield(L,-2,"serial"); lua_pushlstring(L,(const char*)c->raw.p,c->raw.len); lua_setfield(L,-2,"der");
    lua_pushlstring(L,(const char*)c->pk_raw.p,c->pk_raw.len); lua_setfield(L,-2,"key"); lua_pushboolean(L,c->MBEDTLS_PRIVATE(ca_istrue)); lua_setfield(L,-2,"ca");
    if(!mbedtls_oid_get_sig_alg_desc(&c->sig_oid,&s)){ lua_pushstring(L,s); lua_setfield(L,-2,"sig_alg"); }
    put_time(L,&c->valid_from,"from"); put_time(L,&c->valid_to,"to"); put_name(L,&c->subject,"subject"); put_name(L,&c->issuer,"issuer");
    lua_newtable(L); int i = 0; for(const mbedtls_x509_sequence *q = &c->subject_alt_names; q && q->buf.p; q = q->next){ lua_createtable(L,2,0); lua_pushinteger(L, q->buf.tag & 31); lua_rawseti(L,-2,1); lua_pushlstring(L,(const char*)q->buf.p,q->buf.len); lua_rawseti(L,-2,2); lua_rawseti(L,-2,++i); } lua_setfield(L,-2,"alt");
    return 1;
}
static int c_verify(lua_State *L){                                         /* (certificate, authorities, host name|nil) -> flags (0 = good), text */
    mbedtls_x509_crt *c = crt_at(L,1), *ca = crt_at(L,2); const char *host = luaL_optstring(L,3,NULL); uint32_t flags = 0; char text[512] = "";
    int e = mbedtls_x509_crt_verify(c, ca, NULL, host, &flags, NULL, NULL); if(e && !flags) return bad(L,e);
    if(flags) mbedtls_x509_crt_verify_info(text, sizeof text, "", flags);
    lua_pushinteger(L,flags); lua_pushstring(L,text); return 2;
}

static void class(lua_State *L, const char *name, lua_CFunction gc){ if(luaL_newmetatable(L,name)){ lua_pushcfunction(L,gc); lua_setfield(L,-2,"__gc"); lua_pushboolean(L,0); lua_setfield(L,-2,"__metatable"); } lua_pop(L,1); }
void moc_openssl_pk(lua_State *L){
    static const luaL_Reg FNS[] = {{"read",l_read},{"generate",l_generate},{"info",l_info},{"der",l_der},{"numbers",l_numbers},{"from_numbers",l_from_numbers},{"crypt",l_crypt},{"sign",l_sign},{"verify",l_verify},{"same",l_same},
        {"m_new",m_new},{"m_text",m_text},{"m_op",m_op},{"m_cmp",m_cmp},{"m_bits",m_bits},{"m_prime",m_prime},{"c_read",c_read},{"c_info",c_info},{"c_verify",c_verify},{NULL,NULL}};
    class(L,KEY,key_gc); class(L,MPI,mpi_gc); class(L,CRT,crt_gc); luaL_newlib(L,FNS);
}
#endif
