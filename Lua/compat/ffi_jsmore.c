/* ffi_jsmore.c: more native functions for the Node-like runtime of a jscore context (ffi_jsnode.c has the core): host.more, used by Lua/compat/jsnode/crypto.js, zlib.js, child_process.js and
   xxt.js. Bytes come in as Uint8Array; bytes go out through one pending result per thread: a function answers the
   length, take(array) copies it. A failure is a text (OpenSSL's or zlib's), never a made-up result.
     crypto (OpenSSL: the application links 1.1.1, the PC tests load the system's libcrypto.so.3; without it `crypto` is false and the module says so)
       random(array)  md_size(name)  hash_new(name) -> h  update(h, bytes)  hash_final(h, xof length)  hash_copy(h)  hmac_new(name, key) -> h  hmac_final(h)  pbkdf2  scrypt
       cipher_info(name) -> [key, iv, block, mode, flags, nid, short name]  cipher_new(name, encrypt, key, iv, tag length) -> h  cipher_update  cipher_final  cipher_ctl(h, op, value)
       pk_parse  pk_info  pk_export  pk_sign  pk_verify  pk_crypt  pk_generate  pk_derive  pk_raw  pk_getraw  pk_params: keys travel as DER (PKCS#8 private, SubjectPublicKeyInfo public)
     zlib (the system's): z_run(mode, bytes, level, windowBits, memLevel, strategy, dictionary, max output, finish) -> length | [code, text]
     processes: cp_spawn(file, argv, env, cwd, stdio) -> [pid, in, out, err] | -errno  cp_read(fd, max)  cp_write(fd, bytes, offset)  cp_close(fd)  cp_wait(pid) -> [status, signal] | undefined  cp_kill(pid, signal)
     Brotli, numbers for Diffie-Hellman and primes, certificates: ffi_jsrest.h
     lua(module, name, json) -> json: a function of a Lua module of the engine, see xxt.js */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "ffi_lock.h"
#include "ffi_jscore.h"
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include <zlib.h>
#include "mocroot.h"
#include "mocpath.h"                                                     /* after every system header */

extern int moc_host_should_stop(void);
extern void moc_std_track(pid_t pid);
extern char **environ;
void moc_jsmore_host(Ctx ctx, Obj host);

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define UNUSED (void)function; (void)self; (void)exception; (void)count; (void)args
static double num(Ctx ctx, size_t count, const Val args[], size_t i, double def) { return i < count && JSValueGetType(ctx, args[i]) == 3 ? JSValueToNumber(ctx, args[i], NULL) : def; }
static char *str(Ctx ctx, size_t count, const Val args[], size_t i) {    /* to be freed; NULL for null, undefined and nothing */
  if (i >= count || JSValueGetType(ctx, args[i]) < 2) return NULL;
  Str s = JSValueToStringCopy(ctx, args[i], NULL);
  if (!s) return NULL;
  size_t n = JSStringGetMaximumUTF8CStringSize(s);
  char *p = malloc(n ? n : 1);
  if (p) { p[0] = 0; JSStringGetUTF8CString(s, p, n); }
  JSStringRelease(s);
  return p;
}
static Val number(Ctx ctx, double d) { return JSValueMakeNumber(ctx, d); }
static Val string(Ctx ctx, const char *p) { Str s = JSStringCreateWithUTF8CString(p ? p : ""); Val v = JSValueMakeString(ctx, s); JSStringRelease(s); return v; }
static Val undefined(Ctx ctx) { return JSValueMakeUndefined(ctx); }
static const unsigned char *bytes(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  *size = 0;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  size_t n = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  if (error) return NULL;
  unsigned char *p = JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (p && !error && JSObjectGetTypedArrayByteOffset) p += JSObjectGetTypedArrayByteOffset(ctx, o, &error);
  if (error) return NULL;
  *size = n;
  return p ? p : (const unsigned char *)"";
}
/* The pending result of this thread. */
static __thread unsigned char *res;
static __thread size_t res_len;
static unsigned char *room(size_t n) { free(res); res = malloc(n ? n : 1); res_len = res ? n : 0; return res; }
static Val give(Ctx ctx, const void *p, size_t n) { if (!room(n)) return string(ctx, "not enough memory"); if (n) memcpy(res, p, n); return number(ctx, (double)n); }
NATIVE(n_take) {
  UNUSED;
  size_t n = 0;
  unsigned char *p = (unsigned char *)(uintptr_t)bytes(ctx, count, args, 0, &n);
  if (p && res && n >= res_len && res_len) memcpy(p, res, res_len);
  free(res); res = NULL; res_len = 0;
  return undefined(ctx);
}

/* ---------- OpenSSL ---------- */
typedef int (*PassFn)(char *, int, int, void *);
#define MOC_OSSL(X) \
  X(unsigned long, ERR_get_error, ERR_get_error, (void)) X(void, ERR_error_string_n, ERR_error_string_n, (unsigned long, char *, size_t)) X(void, ERR_clear_error, ERR_clear_error, (void)) \
  X(const void *, EVP_get_digestbyname, EVP_get_digestbyname, (const char *)) X(void *, EVP_MD_CTX_new, EVP_MD_CTX_new, (void)) X(void, EVP_MD_CTX_free, EVP_MD_CTX_free, (void *)) \
  X(int, EVP_DigestInit_ex, EVP_DigestInit_ex, (void *, const void *, void *)) X(int, EVP_DigestUpdate, EVP_DigestUpdate, (void *, const void *, size_t)) X(int, EVP_DigestFinal_ex, EVP_DigestFinal_ex, (void *, unsigned char *, unsigned *)) \
  X(int, EVP_DigestFinalXOF, EVP_DigestFinalXOF, (void *, unsigned char *, size_t)) X(int, EVP_MD_CTX_copy_ex, EVP_MD_CTX_copy_ex, (void *, const void *)) X(int, EVP_MD_size, EVP_MD_get_size, (const void *)) \
  X(void *, HMAC_CTX_new, HMAC_CTX_new, (void)) X(int, HMAC_Init_ex, HMAC_Init_ex, (void *, const void *, int, const void *, void *)) X(int, HMAC_Update, HMAC_Update, (void *, const unsigned char *, size_t)) \
  X(int, HMAC_Final, HMAC_Final, (void *, unsigned char *, unsigned *)) X(void, HMAC_CTX_free, HMAC_CTX_free, (void *)) \
  X(int, PKCS5_PBKDF2_HMAC, PKCS5_PBKDF2_HMAC, (const char *, int, const unsigned char *, int, int, const void *, int, unsigned char *)) \
  X(int, EVP_PBE_scrypt, EVP_PBE_scrypt, (const char *, size_t, const unsigned char *, size_t, uint64_t, uint64_t, uint64_t, uint64_t, unsigned char *, size_t)) \
  X(const void *, EVP_get_cipherbyname, EVP_get_cipherbyname, (const char *)) X(void *, EVP_CIPHER_CTX_new, EVP_CIPHER_CTX_new, (void)) X(void, EVP_CIPHER_CTX_free, EVP_CIPHER_CTX_free, (void *)) \
  X(int, EVP_CipherInit_ex, EVP_CipherInit_ex, (void *, const void *, void *, const unsigned char *, const unsigned char *, int)) X(int, EVP_CipherUpdate, EVP_CipherUpdate, (void *, unsigned char *, int *, const unsigned char *, int)) \
  X(int, EVP_CipherFinal_ex, EVP_CipherFinal_ex, (void *, unsigned char *, int *)) X(int, EVP_CIPHER_CTX_ctrl, EVP_CIPHER_CTX_ctrl, (void *, int, int, void *)) X(int, EVP_CIPHER_CTX_set_padding, EVP_CIPHER_CTX_set_padding, (void *, int)) X(void, EVP_CIPHER_CTX_set_flags, EVP_CIPHER_CTX_set_flags, (void *, int)) \
  X(int, EVP_CIPHER_CTX_set_key_length, EVP_CIPHER_CTX_set_key_length, (void *, int)) X(int, EVP_CIPHER_key_length, EVP_CIPHER_get_key_length, (const void *)) X(int, EVP_CIPHER_iv_length, EVP_CIPHER_get_iv_length, (const void *)) \
  X(int, EVP_CIPHER_block_size, EVP_CIPHER_get_block_size, (const void *)) X(unsigned long, EVP_CIPHER_flags, EVP_CIPHER_get_flags, (const void *)) X(int, EVP_CIPHER_nid, EVP_CIPHER_get_nid, (const void *)) \
  X(void *, BIO_new_mem_buf, BIO_new_mem_buf, (const void *, int)) X(void *, BIO_new, BIO_new, (const void *)) X(const void *, BIO_s_mem, BIO_s_mem, (void)) X(int, BIO_free, BIO_free, (void *)) X(long, BIO_ctrl, BIO_ctrl, (void *, int, long, void *)) \
  X(void *, PEM_read_bio_PrivateKey, PEM_read_bio_PrivateKey, (void *, void **, PassFn, void *)) X(void *, PEM_read_bio_PUBKEY, PEM_read_bio_PUBKEY, (void *, void **, PassFn, void *)) \
  X(void *, PEM_read_bio_RSAPublicKey, PEM_read_bio_RSAPublicKey, (void *, void **, PassFn, void *)) X(void *, PEM_read_bio_X509, PEM_read_bio_X509, (void *, void **, PassFn, void *)) \
  X(void *, X509_get_pubkey, X509_get_pubkey, (void *)) X(void, X509_free, X509_free, (void *)) X(void *, d2i_AutoPrivateKey, d2i_AutoPrivateKey, (void **, const unsigned char **, long)) X(void *, d2i_PrivateKey, d2i_PrivateKey, (int, void **, const unsigned char **, long)) \
  X(void *, d2i_PUBKEY, d2i_PUBKEY, (void **, const unsigned char **, long)) X(void *, d2i_RSAPublicKey, d2i_RSAPublicKey, (void **, const unsigned char **, long)) \
  X(void *, d2i_PKCS8PrivateKey_bio, d2i_PKCS8PrivateKey_bio, (void *, void **, PassFn, void *)) X(void *, EVP_PKEY_new, EVP_PKEY_new, (void)) X(int, EVP_PKEY_set1_RSA, EVP_PKEY_set1_RSA, (void *, void *)) \
  X(void, RSA_free, RSA_free, (void *)) X(void, EVP_PKEY_free, EVP_PKEY_free, (void *)) X(int, EVP_PKEY_base_id, EVP_PKEY_get_base_id, (const void *)) X(int, EVP_PKEY_bits, EVP_PKEY_get_bits, (const void *)) \
  X(int, i2d_PUBKEY_bio, i2d_PUBKEY_bio, (void *, void *)) X(int, i2d_PKCS8PrivateKey_bio, i2d_PKCS8PrivateKey_bio, (void *, void *, const void *, char *, int, PassFn, void *)) \
  X(int, i2d_PrivateKey_bio, i2d_PrivateKey_bio, (void *, void *)) X(int, PEM_write_bio_PUBKEY, PEM_write_bio_PUBKEY, (void *, void *)) \
  X(int, PEM_write_bio_PKCS8PrivateKey, PEM_write_bio_PKCS8PrivateKey, (void *, void *, const void *, char *, int, PassFn, void *)) \
  X(int, PEM_write_bio_PrivateKey_traditional, PEM_write_bio_PrivateKey_traditional, (void *, void *, const void *, unsigned char *, int, PassFn, void *)) \
  X(void *, EVP_PKEY_get1_RSA, EVP_PKEY_get1_RSA, (void *)) X(int, PEM_write_bio_RSAPublicKey, PEM_write_bio_RSAPublicKey, (void *, const void *)) X(int, i2d_RSAPublicKey_bio, i2d_RSAPublicKey_bio, (void *, const void *)) \
  X(void, RSA_get0_key, RSA_get0_key, (const void *, const void **, const void **, const void **)) X(int, BN_num_bits, BN_num_bits, (const void *)) X(int, BN_bn2bin, BN_bn2bin, (const void *, unsigned char *)) \
  X(void *, EVP_PKEY_get1_EC_KEY, EVP_PKEY_get1_EC_KEY, (void *)) X(void, EC_KEY_free, EC_KEY_free, (void *)) X(const void *, EC_KEY_get0_group, EC_KEY_get0_group, (const void *)) \
  X(int, EC_GROUP_get_curve_name, EC_GROUP_get_curve_name, (const void *)) X(const char *, OBJ_nid2sn, OBJ_nid2sn, (int)) X(const void *, EC_KEY_get0_public_key, EC_KEY_get0_public_key, (const void *)) \
  X(const void *, EC_KEY_get0_private_key, EC_KEY_get0_private_key, (const void *)) X(size_t, EC_POINT_point2oct, EC_POINT_point2oct, (const void *, const void *, int, unsigned char *, size_t, void *)) \
  X(int, EVP_DigestSignInit, EVP_DigestSignInit, (void *, void **, const void *, void *, void *)) X(int, EVP_DigestSign, EVP_DigestSign, (void *, unsigned char *, size_t *, const unsigned char *, size_t)) \
  X(int, EVP_DigestVerifyInit, EVP_DigestVerifyInit, (void *, void **, const void *, void *, void *)) X(int, EVP_DigestVerify, EVP_DigestVerify, (void *, const unsigned char *, size_t, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_CTX_ctrl_str, EVP_PKEY_CTX_ctrl_str, (void *, const char *, const char *)) X(void *, EVP_PKEY_CTX_new, EVP_PKEY_CTX_new, (void *, void *)) X(void *, EVP_PKEY_CTX_new_id, EVP_PKEY_CTX_new_id, (int, void *)) \
  X(void, EVP_PKEY_CTX_set_cb, EVP_PKEY_CTX_set_cb, (void *, int (*)(void *))) \
  X(void, EVP_PKEY_CTX_free, EVP_PKEY_CTX_free, (void *)) X(int, EVP_PKEY_keygen_init, EVP_PKEY_keygen_init, (void *)) X(int, EVP_PKEY_keygen, EVP_PKEY_keygen, (void *, void **)) \
  X(int, EVP_PKEY_encrypt_init, EVP_PKEY_encrypt_init, (void *)) X(int, EVP_PKEY_encrypt, EVP_PKEY_encrypt, (void *, unsigned char *, size_t *, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_decrypt_init, EVP_PKEY_decrypt_init, (void *)) X(int, EVP_PKEY_decrypt, EVP_PKEY_decrypt, (void *, unsigned char *, size_t *, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_sign_init, EVP_PKEY_sign_init, (void *)) X(int, EVP_PKEY_sign, EVP_PKEY_sign, (void *, unsigned char *, size_t *, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_verify_recover_init, EVP_PKEY_verify_recover_init, (void *)) X(int, EVP_PKEY_verify_recover, EVP_PKEY_verify_recover, (void *, unsigned char *, size_t *, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_derive_init, EVP_PKEY_derive_init, (void *)) X(int, EVP_PKEY_derive_set_peer, EVP_PKEY_derive_set_peer, (void *, void *)) X(int, EVP_PKEY_derive, EVP_PKEY_derive, (void *, unsigned char *, size_t *)) \
  X(void *, EVP_PKEY_new_raw_public_key, EVP_PKEY_new_raw_public_key, (int, void *, const unsigned char *, size_t)) X(void *, EVP_PKEY_new_raw_private_key, EVP_PKEY_new_raw_private_key, (int, void *, const unsigned char *, size_t)) \
  X(int, EVP_PKEY_get_raw_public_key, EVP_PKEY_get_raw_public_key, (const void *, unsigned char *, size_t *)) X(int, EVP_PKEY_get_raw_private_key, EVP_PKEY_get_raw_private_key, (const void *, unsigned char *, size_t *))
#define DECLARE(ret, name, alt, args) static ret (*o_##name) args;
MOC_OSSL(DECLARE)
#if defined(__APPLE__)
#define EXTERN(ret, name, alt, args) extern ret name args;
MOC_OSSL(EXTERN)
#endif
static int ossl(void) {                                                  /* 1: the library is there */
  static int state;
  if (state) return state > 0;
#if defined(__APPLE__)
#define LOAD(ret, name, alt, args) o_##name = name;
  MOC_OSSL(LOAD)
  state = 1;
#else
  const char *own = getenv("MOC_LIBCRYPTO");                             /* the PC tests: the version iOS has (tests/run-automation.sh) */
  void *h = own && *own ? dlopen(own, RTLD_NOW) : dlopen("libcrypto.so.3", RTLD_NOW);
  if (!h) h = dlopen("libcrypto.so.1.1", RTLD_NOW);
  state = h ? 1 : -1;
#define LOAD(ret, name, alt, args) if (h && !(*(void **)&o_##name = dlsym(h, #name)) && !(*(void **)&o_##name = dlsym(h, #alt))) state = -1;
  MOC_OSSL(LOAD)
#endif
  return state > 0;
}
static Val oerr(Ctx ctx, const char *fallback) {
  char text[256];
  unsigned long first = o_ERR_get_error();                               /* Node shows the oldest one */
  o_ERR_clear_error();
  if (!first) return string(ctx, fallback);
  o_ERR_error_string_n(first, text, sizeof text);
  return string(ctx, text);
}

enum { H_MD = 1, H_HMAC, H_CIPHER, H_ZLIB, H_BROTLI };
static void z_free(void *p);
static void br_free(void *p);
typedef struct { uint32_t magic; int kind; void *p; int mdsize; } Handle;
#define MAGIC 0x6d6a7368u
static void *handle_class;
static void handle_free(Obj o) {
  Handle *h = JSObjectGetPrivate(o);
  if (!h) return;
  if (h->p) { if (h->kind == H_MD) o_EVP_MD_CTX_free(h->p); else if (h->kind == H_HMAC) o_HMAC_CTX_free(h->p); else if (h->kind == H_CIPHER) o_EVP_CIPHER_CTX_free(h->p); else if (h->kind == H_ZLIB) z_free(h->p); else if (h->kind == H_BROTLI) br_free(h->p); }
  free(h);
}
static Val handle_new(Ctx ctx, int kind, void *p, int mdsize) {
  Handle *h = malloc(sizeof *h);
  if (!h) return string(ctx, "not enough memory");
  *h = (Handle){MAGIC, kind, p, mdsize};
  if (!handle_class) { ClassDef def = {.name = "NativeHandle", .finalize = handle_free}; handle_class = JSClassCreate(&def); }
  return JSObjectMake(ctx, handle_class, h);
}
static Handle *handle(Ctx ctx, size_t count, const Val args[], size_t i, int kind) {
  if (i >= count || JSValueGetType(ctx, args[i]) != 5) return NULL;
  Handle *h = JSObjectGetPrivate((Obj)(uintptr_t)args[i]);
  return h && h->magic == MAGIC && (h->kind == kind || !kind) && h->p ? h : NULL;
}

NATIVE(c_random) {
  UNUSED;
  size_t n = 0;
  unsigned char *p = (unsigned char *)(uintptr_t)bytes(ctx, count, args, 0, &n);
  if (!p || !n) return number(ctx, 0);
#if defined(__APPLE__)
  arc4random_buf(p, n);
#else
  FILE *f = fopen("/dev/urandom", "rb");
  size_t got = f ? fread(p, 1, n, f) : 0;
  if (f) fclose(f);
  if (got != n) return string(ctx, "no random bytes");
#endif
  return number(ctx, 0);
}
NATIVE(c_md_size) {
  UNUSED;
  char *name = str(ctx, count, args, 0);
  const void *md = name && ossl() ? o_EVP_get_digestbyname(name) : NULL;
  free(name);
  return number(ctx, md ? o_EVP_MD_size(md) : -1);
}
NATIVE(c_hash_new) {
  UNUSED;
  char *name = str(ctx, count, args, 0);
  const void *md = name && ossl() ? o_EVP_get_digestbyname(name) : NULL;
  free(name);
  if (!md) return string(ctx, "Digest method not supported");
  void *c = o_EVP_MD_CTX_new();
  if (!c || o_EVP_DigestInit_ex(c, md, NULL) != 1) { if (c) o_EVP_MD_CTX_free(c); return oerr(ctx, "Digest method not supported"); }
  return handle_new(ctx, H_MD, c, o_EVP_MD_size(md));
}
NATIVE(c_update) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, 0);
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, 1, &n);
  if (!h || !p || h->kind == H_CIPHER) return string(ctx, "bad state");
  return (h->kind == H_MD ? o_EVP_DigestUpdate(h->p, p, n) : o_HMAC_Update(h->p, p, n)) == 1 ? number(ctx, 0) : oerr(ctx, "update failed");
}
NATIVE(c_hash_final) {                                                   /* (h, xof length or -1) */
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_MD);
  double xof = num(ctx, count, args, 1, -1);
  if (!h) return string(ctx, "bad state");
  unsigned n = 0;
  int ok;
  if (xof >= 0) { if (!room((size_t)xof)) return string(ctx, "not enough memory"); ok = xof == 0 ? 1 : o_EVP_DigestFinalXOF(h->p, res, (size_t)xof); }
  else { if (!room(64 + 64)) return string(ctx, "not enough memory"); ok = o_EVP_DigestFinal_ex(h->p, res, &n); res_len = n; }
  o_EVP_MD_CTX_free(h->p); h->p = NULL;
  return ok == 1 ? number(ctx, (double)res_len) : oerr(ctx, "digest failed");
}
NATIVE(c_hash_copy) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_MD);
  if (!h) return string(ctx, "bad state");
  void *c = o_EVP_MD_CTX_new();
  if (!c || o_EVP_MD_CTX_copy_ex(c, h->p) != 1) { if (c) o_EVP_MD_CTX_free(c); return oerr(ctx, "copy failed"); }
  return handle_new(ctx, H_MD, c, h->mdsize);
}
NATIVE(c_hmac_new) {
  UNUSED;
  char *name = str(ctx, count, args, 0);
  size_t n = 0;
  const unsigned char *key = bytes(ctx, count, args, 1, &n);
  const void *md = name && ossl() ? o_EVP_get_digestbyname(name) : NULL;
  free(name);
  if (!md) return string(ctx, "Invalid digest");
  void *c = o_HMAC_CTX_new();
  if (!c || o_HMAC_Init_ex(c, key ? key : (const unsigned char *)"", (int)n, md, NULL) != 1) { if (c) o_HMAC_CTX_free(c); return oerr(ctx, "hmac failed"); }
  return handle_new(ctx, H_HMAC, c, o_EVP_MD_size(md));
}
NATIVE(c_hmac_final) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_HMAC);
  if (!h || !room(128)) return string(ctx, "bad state");
  unsigned n = 0;
  int ok = o_HMAC_Final(h->p, res, &n);
  res_len = n;
  o_HMAC_CTX_free(h->p); h->p = NULL;
  return ok == 1 ? number(ctx, n) : oerr(ctx, "hmac failed");
}
/* PBKDF2 with many rounds, a look at Stop between them: the same bytes as PKCS5_PBKDF2_HMAC. */
static int pbkdf2_long(const void *pass, int pn, const unsigned char *salt, int sn, int rounds, const void *md, size_t len, unsigned char *out) {
  int hl = o_EVP_MD_size(md), ok = hl > 0 && hl <= 64;
  void *h = ok ? o_HMAC_CTX_new() : NULL;
  ok = h && o_HMAC_Init_ex(h, pass, pn, md, NULL) == 1;
  for (uint32_t block = 1; ok && len; block++) {
    unsigned char u[64], t[64], no[4] = {(unsigned char)(block >> 24), (unsigned char)(block >> 16), (unsigned char)(block >> 8), (unsigned char)block};
    size_t k = len < (size_t)hl ? len : (size_t)hl;
    ok = o_HMAC_Init_ex(h, NULL, 0, NULL, NULL) == 1 && o_HMAC_Update(h, salt, (size_t)sn) == 1 && o_HMAC_Update(h, no, 4) == 1 && o_HMAC_Final(h, u, NULL) == 1;
    memcpy(t, u, sizeof t);
    for (int i = 1; ok && i < rounds; i++) {
      if (!(i & 4095) && moc_host_should_stop()) { ok = -1; break; }
      ok = o_HMAC_Init_ex(h, NULL, 0, NULL, NULL) == 1 && o_HMAC_Update(h, u, (size_t)hl) == 1 && o_HMAC_Final(h, u, NULL) == 1;
      for (int j = 0; j < hl; j++) t[j] ^= u[j];
    }
    if (ok < 0) break;
    memcpy(out, t, k); out += k; len -= k;
  }
  if (h) o_HMAC_CTX_free(h);
  return ok;
}
NATIVE(c_pbkdf2) {                                                       /* (password, salt, iterations, length, digest) */
  UNUSED;
  size_t pn = 0, sn = 0;
  const unsigned char *p = bytes(ctx, count, args, 0, &pn), *s = bytes(ctx, count, args, 1, &sn);
  char *name = str(ctx, count, args, 4);
  const void *md = name && ossl() ? o_EVP_get_digestbyname(name) : NULL;
  size_t len = (size_t)num(ctx, count, args, 3, 0);
  free(name);
  if (!md) return string(ctx, "Invalid digest");
  if (!room(len)) return string(ctx, "not enough memory");
  int rounds = (int)num(ctx, count, args, 2, 1), size = o_EVP_MD_size(md);
  if (len && size > 0 && size <= 64 && (double)rounds * (double)(len / (size_t)size + 1) > 200000) { int ok = pbkdf2_long(p ? p : (const unsigned char *)"", (int)pn, s ? s : (const unsigned char *)"", (int)sn, rounds, md, len, res); if (ok != 1) return ok < 0 ? string(ctx, "stopped") : oerr(ctx, "PBKDF2 failed"); }
  else if (len && o_PKCS5_PBKDF2_HMAC(p ? (const char *)p : "", (int)pn, s ? s : (const unsigned char *)"", (int)sn, rounds, md, (int)len, res) != 1) return oerr(ctx, "PBKDF2 failed");
  return number(ctx, (double)len);
}
NATIVE(c_scrypt) {                                                       /* (password, salt, N, r, p, maxmem, length) */
  UNUSED;
  size_t pn = 0, sn = 0;
  const unsigned char *p = bytes(ctx, count, args, 0, &pn), *s = bytes(ctx, count, args, 1, &sn);
  size_t len = (size_t)num(ctx, count, args, 6, 0);
  if (!ossl()) return string(ctx, "no crypto");
  if (!room(len)) return string(ctx, "not enough memory");
  if (o_EVP_PBE_scrypt(p ? (const char *)p : "", pn, s ? s : (const unsigned char *)"", sn, (uint64_t)num(ctx, count, args, 2, 16384), (uint64_t)num(ctx, count, args, 3, 8), (uint64_t)num(ctx, count, args, 4, 1),
                       (uint64_t)num(ctx, count, args, 5, 33554432), len ? res : NULL, len) != 1) return oerr(ctx, "Invalid scrypt params");
  return number(ctx, (double)len);
}

NATIVE(c_cipher_info) {
  UNUSED;
  char *name = str(ctx, count, args, 0);
  const void *c = name && ossl() ? o_EVP_get_cipherbyname(name) : NULL;
  free(name);
  if (!c) return undefined(ctx);
  unsigned long f = o_EVP_CIPHER_flags(c);
  int nid = o_EVP_CIPHER_nid(c);
  Val v[7] = {number(ctx, o_EVP_CIPHER_key_length(c)), number(ctx, o_EVP_CIPHER_iv_length(c)), number(ctx, o_EVP_CIPHER_block_size(c)), number(ctx, (double)(f & 0xF0007)), number(ctx, (double)f), number(ctx, nid),
              string(ctx, nid ? o_OBJ_nid2sn(nid) : "")};
  return JSObjectMakeArray(ctx, 7, v, NULL);
}
NATIVE(c_cipher_new) {                                                   /* (name, encrypt, key, iv, tag length for CCM and OCB or -1) */
  UNUSED;
  char *name = str(ctx, count, args, 0);
  size_t kn = 0, in = 0;
  const unsigned char *key = bytes(ctx, count, args, 2, &kn), *iv = bytes(ctx, count, args, 3, &in);
  int enc = count > 1 && JSValueToBoolean(ctx, args[1]), tag = (int)num(ctx, count, args, 4, -1);
  const void *c = name && ossl() ? o_EVP_get_cipherbyname(name) : NULL;
  free(name);
  if (!c) return string(ctx, "Unknown cipher");
  unsigned long f = o_EVP_CIPHER_flags(c);
  void *x = o_EVP_CIPHER_CTX_new();
  o_ERR_clear_error();
  if (x) o_EVP_CIPHER_CTX_set_flags(x, 1);                               /* EVP_CIPHER_CTX_FLAG_WRAP_ALLOW: 1.1.1 (iOS) refuses the key wrap modes (AES-KW of crypto.subtle) without it */
  int ok = x && o_EVP_CipherInit_ex(x, c, NULL, NULL, NULL, enc) == 1;
  if (ok && (f & 0x200000)) ok = o_EVP_CIPHER_CTX_ctrl(x, 0x9, (int)in, NULL) == 1;                         /* AEAD: the length of the nonce */
  if (ok && tag >= 0 && ((f & 0xF0007) == 7 || (f & 0xF0007) == 0x10003)) ok = o_EVP_CIPHER_CTX_ctrl(x, 0x11, tag, NULL) == 1;
  if (ok && (int)kn != o_EVP_CIPHER_key_length(c)) ok = o_EVP_CIPHER_CTX_set_key_length(x, (int)kn) == 1;
  if (ok) ok = o_EVP_CipherInit_ex(x, NULL, NULL, key ? key : (const unsigned char *)"", in ? iv : NULL, enc) == 1;
  if (!ok) { Val e = oerr(ctx, "cipher failed"); if (x) o_EVP_CIPHER_CTX_free(x); return e; }
  return handle_new(ctx, H_CIPHER, x, 0);
}
NATIVE(c_cipher_update) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_CIPHER);
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, 1, &n);
  if (!h || !p) return string(ctx, "bad state");
  if (!room(n + 64)) return string(ctx, "not enough memory");
  int out = 0;
  o_ERR_clear_error();
  if (o_EVP_CipherUpdate(h->p, res, &out, p, (int)n) != 1) return oerr(ctx, "cipher failed");
  res_len = (size_t)out;
  return number(ctx, out);
}
NATIVE(c_cipher_final) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_CIPHER);
  if (!h || !room(128)) return string(ctx, "bad state");
  int out = 0;
  o_ERR_clear_error();
  if (o_EVP_CipherFinal_ex(h->p, res, &out) != 1) return oerr(ctx, "final failed");
  res_len = (size_t)out;
  return number(ctx, out);
}
NATIVE(c_cipher_ctl) {                                                   /* 1 padding on/off, 2 set the tag, 3 get the tag (length), 4 more authenticated data, 5 the length of the message (CCM) */
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_CIPHER);
  int op = (int)num(ctx, count, args, 1, 0), out = 0;
  size_t n = 0;
  if (!h) return string(ctx, "bad state");
  o_ERR_clear_error();
  if (op == 1) return o_EVP_CIPHER_CTX_set_padding(h->p, (int)num(ctx, count, args, 2, 1)) == 1 ? number(ctx, 0) : oerr(ctx, "failed");
  if (op == 2) { const unsigned char *p = bytes(ctx, count, args, 2, &n); return p && o_EVP_CIPHER_CTX_ctrl(h->p, 0x11, (int)n, (void *)(uintptr_t)p) == 1 ? number(ctx, 0) : oerr(ctx, "failed"); }
  if (op == 3) { n = (size_t)num(ctx, count, args, 2, 16); if (n > 64 || !room(n)) return string(ctx, "failed"); return o_EVP_CIPHER_CTX_ctrl(h->p, 0x10, (int)n, res) == 1 ? number(ctx, (double)n) : oerr(ctx, "failed"); }
  if (op == 4) { const unsigned char *p = bytes(ctx, count, args, 2, &n); return p && o_EVP_CipherUpdate(h->p, NULL, &out, p, (int)n) == 1 ? number(ctx, 0) : oerr(ctx, "failed"); }
  if (op == 5) return o_EVP_CipherUpdate(h->p, NULL, &out, NULL, (int)num(ctx, count, args, 2, 0)) == 1 ? number(ctx, 0) : oerr(ctx, "failed");
  return string(ctx, "failed");
}

/* ---- keys ---- */
typedef struct { const unsigned char *p; size_t n; int asked; } Pass;
static int pass_cb(char *buf, int size, int rw, void *u) {
  (void)rw;
  Pass *pw = u;
  if (!pw || !pw->p) { if (pw) pw->asked = 1; return -1; }
  int n = pw->n > (size_t)size ? size : (int)pw->n;
  memcpy(buf, pw->p, (size_t)n);
  return n;
}
static void *key_of(Ctx ctx, size_t count, const Val args[], size_t i, int priv) {
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, i, &n);
  if (!p || !ossl()) return NULL;
  o_ERR_clear_error();
  return priv ? o_d2i_AutoPrivateKey(NULL, &p, (long)n) : o_d2i_PUBKEY(NULL, &p, (long)n);
}
static Val bio_give(Ctx ctx, void *bio, int ok) {
  Val v;
  char *p = NULL;
  long n = ok == 1 ? o_BIO_ctrl(bio, 3, 0, &p) : -1;
  v = n >= 0 ? give(ctx, p, (size_t)n) : oerr(ctx, "export failed");
  o_BIO_free(bio);
  return v;
}
static Val key_give(Ctx ctx, void *key, int priv) {                      /* frees the key */
  void *bio = o_BIO_new(o_BIO_s_mem());
  int ok = priv ? o_i2d_PKCS8PrivateKey_bio(bio, key, NULL, NULL, 0, NULL, NULL) : o_i2d_PUBKEY_bio(bio, key);
  o_EVP_PKEY_free(key);
  return bio_give(ctx, bio, ok);
}
static void *from_rsa(void *rsa) { void *k = rsa ? o_EVP_PKEY_new() : NULL; if (k) o_EVP_PKEY_set1_RSA(k, rsa); if (rsa) o_RSA_free(rsa); return k; }
NATIVE(c_pk_parse) {                                                     /* (bytes, pem, private, passphrase, "pkcs1" | "pkcs8" | "sec1" | "spki") -> length of the DER; "PASSPHRASE": one is needed */
  UNUSED;
  size_t n = 0, pn = 0;
  const unsigned char *p = bytes(ctx, count, args, 0, &n), *q;
  int pem = count > 1 && JSValueToBoolean(ctx, args[1]), priv = count > 2 && JSValueToBoolean(ctx, args[2]);
  Pass pw = {bytes(ctx, count, args, 3, &pn), 0, 0};
  char *type = str(ctx, count, args, 4);
  void *key = NULL, *bio;
  pw.n = pn;
  if (!p || !ossl()) { free(type); return string(ctx, "no crypto"); }
  o_ERR_clear_error();
  if (pem && priv) { bio = o_BIO_new_mem_buf(p, (int)n); key = o_PEM_read_bio_PrivateKey(bio, NULL, pass_cb, &pw); o_BIO_free(bio); }
  else if (pem) {
    bio = o_BIO_new_mem_buf(p, (int)n); key = o_PEM_read_bio_PUBKEY(bio, NULL, pass_cb, &pw); o_BIO_free(bio);
    if (!key) { bio = o_BIO_new_mem_buf(p, (int)n); key = from_rsa(o_PEM_read_bio_RSAPublicKey(bio, NULL, pass_cb, &pw)); o_BIO_free(bio); }
    if (!key) { bio = o_BIO_new_mem_buf(p, (int)n); void *x = o_PEM_read_bio_X509(bio, NULL, pass_cb, &pw); o_BIO_free(bio); if (x) { key = o_X509_get_pubkey(x); o_X509_free(x); } }
    if (!key) { pw.asked = 0; bio = o_BIO_new_mem_buf(p, (int)n); key = o_PEM_read_bio_PrivateKey(bio, NULL, pass_cb, &pw); o_BIO_free(bio); }
  } else if (priv) {
    if (type && !strcmp(type, "pkcs8") && pw.p) { bio = o_BIO_new_mem_buf(p, (int)n); key = o_d2i_PKCS8PrivateKey_bio(bio, NULL, pass_cb, &pw); o_BIO_free(bio); }
    else {      /* OpenSSL 1.1.1 (iOS) tells the kinds apart by the number of members: an EC key without its public half counts as PKCS#8 and is refused, so the kind is said */
      if (type && !strcmp(type, "sec1")) { q = p; key = o_d2i_PrivateKey(408, NULL, &q, (long)n); if (!key) o_ERR_clear_error(); }
      if (!key) { q = p; key = o_d2i_AutoPrivateKey(NULL, &q, (long)n); }
    }
  } else {
    q = p;
    if (type && !strcmp(type, "pkcs1")) key = from_rsa(o_d2i_RSAPublicKey(NULL, &q, (long)n)); else key = o_d2i_PUBKEY(NULL, &q, (long)n);
    if (!key && (!type || strcmp(type, "spki"))) { q = p; key = o_d2i_AutoPrivateKey(NULL, &q, (long)n); }
  }
  free(type);
  if (!key) return pw.asked ? string(ctx, "PASSPHRASE") : oerr(ctx, "unsupported");
  o_ERR_clear_error();
  return key_give(ctx, key, priv);
}
static const char *key_name(int id) { return id == 6 ? "rsa" : id == 912 ? "rsa-pss" : id == 116 ? "dsa" : id == 408 ? "ec" : id == 1087 ? "ed25519" : id == 1088 ? "ed448" : id == 1034 ? "x25519" : id == 1035 ? "x448" : id == 28 ? "dh" : ""; }
NATIVE(c_pk_info) {                                                      /* (der, private) -> [type, bits, curve] */
  UNUSED;
  int priv = count > 1 && JSValueToBoolean(ctx, args[1]);
  void *key = key_of(ctx, count, args, 0, priv);
  if (!key) return oerr(ctx, "unsupported");
  int id = o_EVP_PKEY_base_id(key);
  const char *curve = "";
  if (id == 408) { void *ec = o_EVP_PKEY_get1_EC_KEY(key); if (ec) { int nid = o_EC_GROUP_get_curve_name(o_EC_KEY_get0_group(ec)); curve = nid ? o_OBJ_nid2sn(nid) : ""; o_EC_KEY_free(ec); } }
  Val v[3] = {string(ctx, key_name(id)), number(ctx, o_EVP_PKEY_bits(key)), string(ctx, curve)};
  o_EVP_PKEY_free(key);
  return JSObjectMakeArray(ctx, 3, v, NULL);
}
/* The numbers of a key, each as 4 bytes of length (big-endian) and the bytes: RSA n, e; EC the point (0x04, x, y) and, of a private key, d. */
NATIVE(c_pk_params) {
  UNUSED;
  int priv = count > 1 && JSValueToBoolean(ctx, args[1]);
  void *key = key_of(ctx, count, args, 0, priv);
  if (!key) return oerr(ctx, "unsupported");
  int id = o_EVP_PKEY_base_id(key);
  unsigned char *out = malloc(8192), *at = out;
  const void *bn[3] = {NULL, NULL, NULL};
  size_t k = 0;
  if (out && (id == 6 || id == 912)) {
    void *rsa = o_EVP_PKEY_get1_RSA(key);
    if (rsa) { o_RSA_get0_key(rsa, &bn[0], &bn[1], &bn[2]); for (int i = 0; i < 2; i++) if (bn[i] && (k = (size_t)(o_BN_num_bits(bn[i]) + 7) / 8) < 2048) { at[0] = 0; at[1] = 0; at[2] = (unsigned char)(k >> 8); at[3] = (unsigned char)k; o_BN_bn2bin(bn[i], at + 4); at += 4 + k; } o_RSA_free(rsa); }
  } else if (out && id == 408) {
    void *ec = o_EVP_PKEY_get1_EC_KEY(key);
    if (ec) {
      k = o_EC_POINT_point2oct(o_EC_KEY_get0_group(ec), o_EC_KEY_get0_public_key(ec), 4, at + 4, 1024, NULL);
      at[0] = 0; at[1] = 0; at[2] = (unsigned char)(k >> 8); at[3] = (unsigned char)k; at += 4 + k;
      const void *d = priv ? o_EC_KEY_get0_private_key(ec) : NULL;
      if (d) { k = (size_t)(o_BN_num_bits(d) + 7) / 8; at[0] = 0; at[1] = 0; at[2] = (unsigned char)(k >> 8); at[3] = (unsigned char)k; o_BN_bn2bin(d, at + 4); at += 4 + k; }
      o_EC_KEY_free(ec);
    }
  }
  o_EVP_PKEY_free(key);
  Val v = out ? give(ctx, out, (size_t)(at - out)) : string(ctx, "not enough memory");
  free(out);
  return v;
}
NATIVE(c_pk_export) {                                                    /* (der, private, type, pem, cipher, passphrase) */
  UNUSED;
  int priv = count > 1 && JSValueToBoolean(ctx, args[1]), pem = count > 3 && JSValueToBoolean(ctx, args[3]), ok = 0;
  char *type = str(ctx, count, args, 2), *cname = str(ctx, count, args, 4);
  size_t pn = 0;
  const unsigned char *pass = bytes(ctx, count, args, 5, &pn);
  void *key = key_of(ctx, count, args, 0, priv);
  const void *cipher = cname ? o_EVP_get_cipherbyname(cname) : NULL;
  if (!key || (cname && !cipher)) { Val e = key ? string(ctx, "Unknown cipher") : oerr(ctx, "unsupported"); if (key) o_EVP_PKEY_free(key); free(type); free(cname); return e; }
  void *bio = o_BIO_new(o_BIO_s_mem());
  const char *t = type ? type : "";
  if (!priv) {
    if (!strcmp(t, "pkcs1")) { void *rsa = o_EVP_PKEY_get1_RSA(key); if (rsa) { ok = pem ? o_PEM_write_bio_RSAPublicKey(bio, rsa) : o_i2d_RSAPublicKey_bio(bio, rsa); o_RSA_free(rsa); } }
    else ok = pem ? o_PEM_write_bio_PUBKEY(bio, key) : o_i2d_PUBKEY_bio(bio, key);
  } else if (!strcmp(t, "pkcs8")) ok = pem ? o_PEM_write_bio_PKCS8PrivateKey(bio, key, cipher, (char *)(uintptr_t)pass, (int)pn, NULL, NULL) : o_i2d_PKCS8PrivateKey_bio(bio, key, cipher, (char *)(uintptr_t)pass, (int)pn, NULL, NULL);
  else ok = pem ? o_PEM_write_bio_PrivateKey_traditional(bio, key, cipher, (unsigned char *)(uintptr_t)pass, (int)pn, NULL, NULL) : o_i2d_PrivateKey_bio(bio, key);
  o_EVP_PKEY_free(key); free(type); free(cname);
  return bio_give(ctx, bio, ok > 0 ? 1 : 0);
}
static int rsa_options(void *pctx, int padding, int saltlen, int sign) {
  char text[32];
  if (padding == 6) {
    if (o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_padding_mode", "pss") <= 0) return 0;
    if (saltlen == -1) snprintf(text, sizeof text, "digest"); else if (saltlen < -1) snprintf(text, sizeof text, sign ? "max" : "auto"); else snprintf(text, sizeof text, "%d", saltlen);
    if (o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_pss_saltlen", text) <= 0) return 0;
  } else if (padding == 3) return o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_padding_mode", "none") > 0;
  return 1;
}
NATIVE(c_pk_sign) {                                                      /* (der, digest or null, data, padding, salt length) */
  UNUSED;
  void *key = key_of(ctx, count, args, 0, 1), *pctx = NULL, *m;
  char *name = str(ctx, count, args, 1);
  size_t n = 0, len = 0;
  const unsigned char *p = bytes(ctx, count, args, 2, &n);
  const void *md = name ? o_EVP_get_digestbyname(name) : NULL;
  if (!key || (name && !md) || !p) { Val e = key && name && !md ? string(ctx, "Invalid digest") : oerr(ctx, "unsupported"); if (key) o_EVP_PKEY_free(key); free(name); return e; }
  free(name);
  m = o_EVP_MD_CTX_new();
  int id = o_EVP_PKEY_base_id(key), ok = o_EVP_DigestSignInit(m, &pctx, md, NULL, key) == 1;
  if (ok && (id == 6 || id == 912)) ok = rsa_options(pctx, (int)num(ctx, count, args, 3, id == 912 ? 6 : 1), (int)num(ctx, count, args, 4, -2), 1);
  if (ok) ok = o_EVP_DigestSign(m, NULL, &len, p, n) == 1 && room(len) && o_EVP_DigestSign(m, res, &len, p, n) == 1;
  if (ok) res_len = len;
  Val v = ok ? number(ctx, (double)len) : oerr(ctx, "sign failed");
  o_EVP_MD_CTX_free(m); o_EVP_PKEY_free(key);
  return v;
}
NATIVE(c_pk_verify) {                                                    /* (der, private, digest or null, data, signature, padding, salt length) -> true | false | text */
  UNUSED;
  void *key = key_of(ctx, count, args, 0, count > 1 && JSValueToBoolean(ctx, args[1])), *pctx = NULL, *m;
  char *name = str(ctx, count, args, 2);
  size_t n = 0, sn = 0;
  const unsigned char *p = bytes(ctx, count, args, 3, &n), *s = bytes(ctx, count, args, 4, &sn);
  const void *md = name ? o_EVP_get_digestbyname(name) : NULL;
  if (!key || (name && !md) || !p || !s) { Val e = key && name && !md ? string(ctx, "Invalid digest") : oerr(ctx, "unsupported"); if (key) o_EVP_PKEY_free(key); free(name); return e; }
  free(name);
  m = o_EVP_MD_CTX_new();
  int id = o_EVP_PKEY_base_id(key), ok = o_EVP_DigestVerifyInit(m, &pctx, md, NULL, key) == 1;
  if (ok && (id == 6 || id == 912)) ok = rsa_options(pctx, (int)num(ctx, count, args, 5, id == 912 ? 6 : 1), (int)num(ctx, count, args, 6, -2), 0);
  Val v = !ok ? oerr(ctx, "verify failed") : JSValueMakeBoolean(ctx, o_EVP_DigestVerify(m, s, sn, p, n) == 1);
  o_ERR_clear_error();
  o_EVP_MD_CTX_free(m); o_EVP_PKEY_free(key);
  return v;
}
NATIVE(c_pk_crypt) {                                                     /* (0 public encrypt | 1 private decrypt | 2 private encrypt | 3 public decrypt, der, private, data, padding, oaep hash, oaep label as hex) */
  UNUSED;
  int op = (int)num(ctx, count, args, 0, 0), padding = (int)num(ctx, count, args, 4, 1), ok;
  void *key = key_of(ctx, count, args, 1, count > 2 && JSValueToBoolean(ctx, args[2])), *pctx;
  size_t n = 0, len = 0;
  const unsigned char *p = bytes(ctx, count, args, 3, &n);
  char *hash = str(ctx, count, args, 5), *label = str(ctx, count, args, 6);
  if (!key || !p) { Val e = oerr(ctx, "unsupported"); if (key) o_EVP_PKEY_free(key); free(hash); free(label); return e; }
  pctx = o_EVP_PKEY_CTX_new(key, NULL);
  ok = pctx && (op == 0 ? o_EVP_PKEY_encrypt_init(pctx) : op == 1 ? o_EVP_PKEY_decrypt_init(pctx) : op == 2 ? o_EVP_PKEY_sign_init(pctx) : o_EVP_PKEY_verify_recover_init(pctx)) == 1;
  if (ok) ok = o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_padding_mode", padding == 4 ? "oaep" : padding == 3 ? "none" : "pkcs1") > 0;
  if (ok && padding == 4 && hash) ok = o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_oaep_md", hash) > 0;
  if (ok && padding == 4 && label && *label) ok = o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_oaep_label", label) > 0;
  int (*run)(void *, unsigned char *, size_t *, const unsigned char *, size_t) = op == 0 ? o_EVP_PKEY_encrypt : op == 1 ? o_EVP_PKEY_decrypt : op == 2 ? o_EVP_PKEY_sign : o_EVP_PKEY_verify_recover;
  if (ok) ok = run(pctx, NULL, &len, p, n) == 1 && room(len) && run(pctx, res, &len, p, n) == 1;
  if (ok) res_len = len;
  Val v = ok ? number(ctx, (double)len) : oerr(ctx, "operation failed");
  if (pctx) o_EVP_PKEY_CTX_free(pctx);
  o_EVP_PKEY_free(key); free(hash); free(label);
  return v;
}
static int key_id(const char *t) { return !t ? 0 : !strcmp(t, "rsa") ? 6 : !strcmp(t, "rsa-pss") ? 912 : !strcmp(t, "ec") ? 408 : !strcmp(t, "ed25519") ? 1087 : !strcmp(t, "ed448") ? 1088 : !strcmp(t, "x25519") ? 1034 : !strcmp(t, "x448") ? 1035 : 0; }
static int key_goes_on(void *pctx) { (void)pctx; return !moc_host_should_stop(); }
NATIVE(c_pk_generate) {                                                  /* (type, bits, public exponent, curve) -> private key */
  UNUSED;
  char *type = str(ctx, count, args, 0), *curve = str(ctx, count, args, 3), text[32];
  int id = key_id(type), ok;
  void *pctx = id && ossl() ? o_EVP_PKEY_CTX_new_id(id, NULL) : NULL, *key = NULL;
  if (pctx) o_ERR_clear_error();
  ok = pctx && o_EVP_PKEY_keygen_init(pctx) == 1;
  if (ok && (id == 6 || id == 912)) {
    snprintf(text, sizeof text, "%d", (int)num(ctx, count, args, 1, 2048)); ok = o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_keygen_bits", text) > 0;
    snprintf(text, sizeof text, "%.0f", num(ctx, count, args, 2, 65537)); if (ok) ok = o_EVP_PKEY_CTX_ctrl_str(pctx, "rsa_keygen_pubexp", text) > 0;
  }
  if (ok && id == 408) ok = curve && o_EVP_PKEY_CTX_ctrl_str(pctx, "ec_paramgen_curve", curve) > 0 && o_EVP_PKEY_CTX_ctrl_str(pctx, "ec_param_enc", "named_curve") > 0;
  if (ok) { o_EVP_PKEY_CTX_set_cb(pctx, key_goes_on); ok = o_EVP_PKEY_keygen(pctx, &key) == 1 && key; }
  Val v = ok ? key_give(ctx, key, 1) : pctx ? oerr(ctx, id == 408 ? "Invalid EC curve name" : "key generation failed") : string(ctx, "unsupported");
  if (pctx) o_EVP_PKEY_CTX_free(pctx);
  free(type); free(curve);
  return v;
}
NATIVE(c_pk_derive) {                                                    /* (private der, public der) -> shared secret */
  UNUSED;
  void *key = key_of(ctx, count, args, 0, 1), *peer = key_of(ctx, count, args, 1, 0), *pctx = NULL;
  size_t len = 0;
  int ok = key && peer && (pctx = o_EVP_PKEY_CTX_new(key, NULL)) && o_EVP_PKEY_derive_init(pctx) == 1 && o_EVP_PKEY_derive_set_peer(pctx, peer) == 1 && o_EVP_PKEY_derive(pctx, NULL, &len) == 1 && room(len) &&
           o_EVP_PKEY_derive(pctx, res, &len) == 1;
  if (ok) res_len = len;
  Val v = ok ? number(ctx, (double)len) : oerr(ctx, "derive failed");
  if (pctx) o_EVP_PKEY_CTX_free(pctx);
  if (key) o_EVP_PKEY_free(key);
  if (peer) o_EVP_PKEY_free(peer);
  return v;
}
NATIVE(c_pk_raw) {                                                       /* (type, private, raw bytes) -> der */
  UNUSED;
  char *type = str(ctx, count, args, 0);
  int id = key_id(type), priv = count > 1 && JSValueToBoolean(ctx, args[1]);
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, 2, &n);
  free(type);
  if (id < 1034 || !p || !ossl()) return string(ctx, "unsupported");
  o_ERR_clear_error();
  void *key = priv ? o_EVP_PKEY_new_raw_private_key(id, NULL, p, n) : o_EVP_PKEY_new_raw_public_key(id, NULL, p, n);
  return key ? key_give(ctx, key, priv) : oerr(ctx, "Invalid key");
}
NATIVE(c_pk_getraw) {                                                    /* (der, private, want the private bytes) */
  UNUSED;
  int priv = count > 1 && JSValueToBoolean(ctx, args[1]), secret = count > 2 && JSValueToBoolean(ctx, args[2]);
  void *key = key_of(ctx, count, args, 0, priv);
  size_t len = 128;
  if (!key || !room(len)) { if (key) o_EVP_PKEY_free(key); return oerr(ctx, "unsupported"); }
  int ok = (secret ? o_EVP_PKEY_get_raw_private_key(key, res, &len) : o_EVP_PKEY_get_raw_public_key(key, res, &len)) == 1;
  if (ok) res_len = len;
  o_EVP_PKEY_free(key);
  return ok ? number(ctx, (double)len) : oerr(ctx, "unsupported");
}

/* ---------- zlib ---------- */
#if !defined(__APPLE__)
/* The test builds do not link zlib: take it from the system library (as std_libs.c does). */
static void *zdl(const char *name) { static void *h; if (!h) h = dlopen("libz.so.1", RTLD_NOW); return h ? dlsym(h, name) : NULL; }
#define ZF(type, name) ((type)zdl(name))
static int z_there(void) { return zdl("inflate") != NULL; }
static int zm_deflateInit2(z_streamp s, int l, int m, int w, int e, int t) { return ZF(int (*)(z_streamp, int, int, int, int, int, const char *, int), "deflateInit2_")(s, l, m, w, e, t, ZLIB_VERSION, (int)sizeof(z_stream)); }
static int zm_inflateInit2(z_streamp s, int w) { return ZF(int (*)(z_streamp, int, const char *, int), "inflateInit2_")(s, w, ZLIB_VERSION, (int)sizeof(z_stream)); }
static int zm_deflate(z_streamp s, int f) { return ZF(int (*)(z_streamp, int), "deflate")(s, f); }
static int zm_inflate(z_streamp s, int f) { return ZF(int (*)(z_streamp, int), "inflate")(s, f); }
static int zm_deflateEnd(z_streamp s) { return ZF(int (*)(z_streamp), "deflateEnd")(s); }
static int zm_inflateEnd(z_streamp s) { return ZF(int (*)(z_streamp), "inflateEnd")(s); }
static int zm_deflateSetDictionary(z_streamp s, const Bytef *d, uInt n) { return ZF(int (*)(z_streamp, const Bytef *, uInt), "deflateSetDictionary")(s, d, n); }
static int zm_inflateSetDictionary(z_streamp s, const Bytef *d, uInt n) { return ZF(int (*)(z_streamp, const Bytef *, uInt), "inflateSetDictionary")(s, d, n); }
static int zm_deflateParams(z_streamp s, int l, int t) { return ZF(int (*)(z_streamp, int, int), "deflateParams")(s, l, t); }
static int zm_inflateReset(z_streamp s) { return ZF(int (*)(z_streamp), "inflateReset")(s); }
static uLong zm_crc32(uLong c, const Bytef *p, uInt n) { return ZF(uLong (*)(uLong, const Bytef *, uInt), "crc32")(c, p, n); }
#else
static int z_there(void) { return 1; }
#define zm_deflateInit2 deflateInit2
#define zm_inflateInit2 inflateInit2
#define zm_deflate deflate
#define zm_inflate inflate
#define zm_deflateEnd deflateEnd
#define zm_inflateEnd inflateEnd
#define zm_deflateSetDictionary deflateSetDictionary
#define zm_inflateSetDictionary inflateSetDictionary
#define zm_inflateReset inflateReset
#define zm_deflateParams deflateParams
#define zm_crc32 crc32
#endif
static Val z_error(Ctx ctx, int code, const char *text) { Val v[2] = {number(ctx, code), string(ctx, text)}; return JSObjectMakeArray(ctx, 2, v, NULL); }
/* (mode: 1 deflate, 2 inflate, 3 gzip, 4 gunzip, 5 deflateRaw, 6 inflateRaw, 7 unzip; bytes, level, windowBits, memLevel, strategy, dictionary, most output, finish flush) -> length | [code, text]
   Node's texts for the codes are made in zlib.js; text here is zlib's own message when it gave one. */
#define Z_PART 0x400000u                                                    /* most bytes in one call of zlib, so that Stop is seen between them */
#define Z_MOST 0x20000000u                                                  /* the room for a result grows no further: the system ends an app that takes gigabytes */
NATIVE(z_run) {
  UNUSED;
  int mode = (int)num(ctx, count, args, 0, 0), level = (int)num(ctx, count, args, 2, -1), bits = (int)num(ctx, count, args, 3, 15), mem = (int)num(ctx, count, args, 4, 8), strategy = (int)num(ctx, count, args, 5, 0);
  int finish = (int)num(ctx, count, args, 8, Z_FINISH), pack = mode == 1 || mode == 3 || mode == 5, r;
  size_t n = 0, dn = 0, cap, len = 0;
  const unsigned char *p = bytes(ctx, count, args, 1, &n), *dict = bytes(ctx, count, args, 6, &dn);
  double most = num(ctx, count, args, 7, 2147483647.0);
  if (!z_there()) return z_error(ctx, Z_VERSION_ERROR, "zlib is not available");
  if (!p) return z_error(ctx, Z_STREAM_ERROR, "no data");
  z_stream s;
  memset(&s, 0, sizeof s);
  int w = mode == 3 || mode == 4 ? bits + 16 : mode == 5 || mode == 6 ? -bits : mode == 7 ? bits + 32 : bits;
  r = pack ? zm_deflateInit2(&s, level, Z_DEFLATED, w, mem, strategy) : zm_inflateInit2(&s, w);
  if (r != Z_OK) return z_error(ctx, r, s.msg ? s.msg : "Init error");
  if (dict && dn && pack) r = zm_deflateSetDictionary(&s, dict, (uInt)dn);
  if (dict && dn && mode == 6) r = zm_inflateSetDictionary(&s, dict, (uInt)dn);
  if (r != Z_OK) { if (pack) zm_deflateEnd(&s); else zm_inflateEnd(&s); return z_error(ctx, r, "Failed to set dictionary"); }
  cap = pack ? n + n / 1000 + 128 : n * 4 + 256;
  unsigned char *out = malloc(cap);
  const char *why = NULL;
  s.next_in = (Bytef *)(uintptr_t)p;
  int stored = pack && !level; size_t most_out = stored ? 0x40000000 : Z_PART;                       /* level 0 cuts its blocks where a call ends */
  while (out) {
    if (moc_host_should_stop()) { r = Z_BUF_ERROR; why = "stopped"; break; }
    if (len == cap) { if ((double)cap > most) { r = Z_BUF_ERROR; why = "TOOBIG"; break; } unsigned char *more = cap >= Z_MOST ? NULL : realloc(out, cap * 2); if (!more) { free(out); out = NULL; break; } out = more; cap *= 2; }
    s.next_out = out + len; s.avail_out = (uInt)(cap - len > most_out ? most_out : cap - len);
    size_t left = n - (size_t)(s.next_in - p); int part = !stored && left > Z_PART; s.avail_in = part ? Z_PART : (uInt)left;
    uInt before = s.avail_out;
    r = pack ? zm_deflate(&s, part ? Z_NO_FLUSH : finish) : zm_inflate(&s, finish == Z_FINISH ? Z_SYNC_FLUSH : finish);
    len += before - s.avail_out;
    if (r == Z_NEED_DICT && dict && dn) { r = zm_inflateSetDictionary(&s, dict, (uInt)dn); if (r == Z_OK) continue; r = Z_NEED_DICT; why = "Bad dictionary"; break; }
    if (r == Z_NEED_DICT) { why = "Missing dictionary"; break; }
    if (r == Z_STREAM_END) {
      if (!pack && (mode == 4 || mode == 7) && s.next_in < p + n && s.next_in[0] == 0x1f) { zm_inflateReset(&s); continue; }      /* another gzip member follows, as Node reads them */
      break;
    }
    if (r == Z_BUF_ERROR && s.avail_out == 0) continue;
    if (part && r == Z_OK) continue;
    if (r == Z_OK && pack && finish != Z_FINISH && s.avail_in == 0 && s.avail_out > 0) break;
    if (r == Z_OK && (s.avail_in > 0 || s.avail_out == 0 || pack)) continue;
    if (r == Z_OK || r == Z_BUF_ERROR) { if (finish == Z_FINISH) { r = Z_BUF_ERROR; why = "unexpected end of file"; } else r = Z_OK; break; }
    break;
  }
  if (out && (double)len > most) { r = Z_BUF_ERROR; why = "TOOBIG"; }
  Val v;
  if (!out) v = z_error(ctx, Z_MEM_ERROR, "not enough memory");
  else if (r == Z_STREAM_END || (r == Z_OK && !why)) v = give(ctx, out, len);
  else v = z_error(ctx, r, why ? why : s.msg ? s.msg : "");
  if (pack) zm_deflateEnd(&s); else zm_inflateEnd(&s);
  free(out);
  return v;
}
/* A stream that lives between calls: z_new(mode, level, windowBits, memLevel, strategy, dictionary) -> handle | [code, text]; z_step(handle, bytes, flush) -> length of what came out (take()) | [code, text];
   z_params(handle, level, strategy) likewise. The handle frees it. */
typedef struct { z_stream s; int mode, pack, ended, fed; unsigned char *dict; size_t dn; } ZStream;
static void z_free(void *p) { ZStream *z = p; if (z->pack) zm_deflateEnd(&z->s); else zm_inflateEnd(&z->s); free(z->dict); free(z); }
NATIVE(z_new) {
  UNUSED;
  int mode = (int)num(ctx, count, args, 0, 0), bits = (int)num(ctx, count, args, 2, 15), r;
  size_t dn = 0;
  const unsigned char *dict = bytes(ctx, count, args, 5, &dn);
  if (!z_there()) return z_error(ctx, Z_VERSION_ERROR, "zlib is not available");
  ZStream *z = calloc(1, sizeof *z);
  if (!z) return z_error(ctx, Z_MEM_ERROR, "not enough memory");
  z->mode = mode; z->pack = mode == 1 || mode == 3 || mode == 5;
  int w = mode == 3 || mode == 4 ? bits + 16 : mode == 5 || mode == 6 ? -bits : mode == 7 ? bits + 32 : bits;
  r = z->pack ? zm_deflateInit2(&z->s, (int)num(ctx, count, args, 1, -1), Z_DEFLATED, w, (int)num(ctx, count, args, 3, 8), (int)num(ctx, count, args, 4, 0)) : zm_inflateInit2(&z->s, w);
  if (r != Z_OK) { free(z); return z_error(ctx, r, "Init error"); }
  if (dict && dn) {
    if (z->pack) r = zm_deflateSetDictionary(&z->s, dict, (uInt)dn);
    else if (mode == 6) r = zm_inflateSetDictionary(&z->s, dict, (uInt)dn);
    else if ((z->dict = malloc(dn))) { memcpy(z->dict, dict, dn); z->dn = dn; } else r = Z_MEM_ERROR;
    if (r != Z_OK) { z_free(z); return z_error(ctx, r, "Failed to set dictionary"); }
  }
  return handle_new(ctx, H_ZLIB, z, 0);
}
NATIVE(z_step) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_ZLIB);
  size_t n = 0, len = 0, cap;
  const unsigned char *p = bytes(ctx, count, args, 1, &n);
  int flush = (int)num(ctx, count, args, 2, 0), r = Z_OK;
  if (!h) return z_error(ctx, Z_STREAM_ERROR, "the stream is closed");
  ZStream *z = h->p;
  z_stream *s = &z->s;
  const char *why = NULL;
  if (n) z->fed = 1;
  cap = z->pack ? n + n / 1000 + 128 : n * 4 + 256;
  unsigned char *out = malloc(cap);
  s->next_in = (Bytef *)(uintptr_t)p;
  while (out) {
    if (moc_host_should_stop()) { r = Z_BUF_ERROR; why = "stopped"; break; }
    size_t left = p ? n - (size_t)(s->next_in - p) : 0; int part = left > Z_PART; s->avail_in = part ? Z_PART : (uInt)left;
    if (z->ended) {                                                        /* after its end: another gzip member, or bytes that do not belong to it */
      if (z->pack || !(z->mode == 4 || z->mode == 7) || !s->avail_in || s->next_in[0] != 0x1f) break;
      zm_inflateReset(s); z->ended = 0;
    }
    if (len == cap) { unsigned char *more = cap < Z_MOST ? realloc(out, cap * 2) : NULL; if (!more) { free(out); out = NULL; break; } out = more; cap *= 2; }
    uInt before = s->avail_out = (uInt)(cap - len > Z_PART ? Z_PART : cap - len);
    s->next_out = out + len;
    r = z->pack ? zm_deflate(s, part ? Z_NO_FLUSH : flush) : zm_inflate(s, Z_SYNC_FLUSH);
    len += before - s->avail_out;
    if (r == Z_NEED_DICT && z->dn) { r = zm_inflateSetDictionary(s, z->dict, (uInt)z->dn); if (r == Z_OK) continue; r = Z_NEED_DICT; why = "Bad dictionary"; break; }
    if (r == Z_NEED_DICT) { why = "Missing dictionary"; break; }
    if (r == Z_STREAM_END) { z->ended = 1; r = Z_OK; if (z->pack) break; continue; }
    if (r != Z_OK && r != Z_BUF_ERROR) break;
    r = Z_OK;                                                              /* Z_BUF_ERROR: nothing left to do, or no room */
    if (s->avail_out == 0 || part) continue;
    if (!s->avail_in) break;
  }
  if (out && r == Z_OK && flush == Z_FINISH && !z->pack && !z->ended && z->fed) { r = Z_BUF_ERROR; why = "unexpected end of file"; }
  Val v = !out ? z_error(ctx, Z_MEM_ERROR, "not enough memory") : r == Z_OK ? give(ctx, out, len) : z_error(ctx, r, why ? why : s->msg ? s->msg : "");
  s->next_in = NULL; s->avail_in = 0;
  free(out);
  return v;
}
NATIVE(z_params) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_ZLIB);
  unsigned char out[1024];
  if (!h || !((ZStream *)h->p)->pack) return z_error(ctx, Z_STREAM_ERROR, "the stream is closed");
  z_stream *s = &((ZStream *)h->p)->s;
  s->next_in = NULL; s->avail_in = 0; s->next_out = out; s->avail_out = sizeof out;
  int r = zm_deflateParams(s, (int)num(ctx, count, args, 1, -1), (int)num(ctx, count, args, 2, 0));
  return r == Z_OK || r == Z_BUF_ERROR ? give(ctx, out, sizeof out - s->avail_out) : z_error(ctx, r, s->msg ? s->msg : "Failed to set parameters");
}
NATIVE(z_crc) {
  UNUSED;
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, 0, &n);
  if (!z_there() || !p) return undefined(ctx);
  return number(ctx, (double)zm_crc32((uLong)num(ctx, count, args, 1, 0), p, (uInt)n));
}

/* ---------- processes ---------- */
static char **strings(Ctx ctx, Val v, size_t *n) {                       /* a list of texts, NULL at its end; NULL when v is no object */
  *n = 0;
  if (!v || JSValueGetType(ctx, v) != 5) return NULL;
  Obj o = (Obj)(uintptr_t)v;
  Str ls = JSStringCreateWithUTF8CString("length");
  size_t len = (size_t)JSValueToNumber(ctx, JSObjectGetProperty(ctx, o, ls, NULL), NULL);
  JSStringRelease(ls);
  if (len > 65536) return NULL;
  char **out = calloc(len + 1, sizeof *out);
  if (!out) return NULL;
  for (size_t i = 0; i < len; i++) { Val item = JSObjectGetPropertyAtIndex(ctx, o, (unsigned)i, NULL); out[i] = str(ctx, 1, &item, 0); if (!out[i]) out[i] = strdup(""); }
  *n = len;
  return out;
}
static void strings_free(char **s) { if (!s) return; for (char **p = s; *p; p++) free(*p); free(s); }
/* (file, argv, env or null, cwd or null, [stdin, stdout, stderr]: 0 a pipe, 1 /dev/null, 2 the app's own, 3 stderr into the pipe of stdout) -> [pid, in, out, err] (-1: no pipe) | -errno.
   As the engine's own spawn (std_proc.c): the program runs as root where the system allows and as the app otherwise, leads a process group of its own, and ends with the script. */
const char *moc_find_shell(void);                                        /* std_proc.c */
NATIVE(cp_spawn) {
  UNUSED;
  char *file = str(ctx, count, args, 0), *cwd = str(ctx, count, args, 3), prog[MOC_PATH_MAX], dir[MOC_PATH_MAX];
  size_t an = 0, en = 0, mn = 0;
  char **argv = strings(ctx, count > 1 ? args[1] : NULL, &an), **env = strings(ctx, count > 2 ? args[2] : NULL, &en), **modes = strings(ctx, count > 4 ? args[4] : NULL, &mn);
  int e = 0, pipes[3][2] = {{-1, -1}, {-1, -1}, {-1, -1}}, here = -1, mode[3] = {0, 0, 0};
  pid_t pid = 0;
  for (size_t i = 0; i < 3 && i < mn; i++) mode[i] = atoi(modes[i]);
  if (!file || !*file || !argv || !an) e = ENOENT;
  if (!e) { const char *m = moc_path_map(file, prog); if (m != prog) snprintf(prog, sizeof prog, "%s", m); }
  if (!e && (!strcmp(prog, "sh") || !strcmp(prog, "/bin/sh")) && access("/bin/sh", X_OK)) { const char *s = moc_find_shell(); if (s) snprintf(prog, sizeof prog, "%s", s); }      /* the one of the jailbreak */
  if (!e && cwd) { const char *m = moc_path_map(cwd, dir); if (m != dir) snprintf(dir, sizeof dir, "%s", m); struct stat st; if (stat(dir, &st)) e = errno; else if (!S_ISDIR(st.st_mode)) e = ENOTDIR; }
  for (int i = 0; i < 3 && !e; i++) if (mode[i] == 0) { if (pipe(pipes[i])) e = errno; else { fcntl(pipes[i][0], F_SETFD, FD_CLOEXEC); fcntl(pipes[i][1], F_SETFD, FD_CLOEXEC); } }
  if (!e) {
    posix_spawn_file_actions_t fa; posix_spawnattr_t at;
    short flags = POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETPGROUP;
    sigset_t def, none;
    posix_spawn_file_actions_init(&fa); posix_spawnattr_init(&at);
    sigemptyset(&none); sigemptyset(&def);
    { static const int s[] = {SIGPIPE, SIGINT, SIGQUIT, SIGTERM, SIGHUP, SIGCHLD, SIGALRM, SIGUSR1, SIGUSR2}; for (size_t i = 0; i < sizeof s / sizeof *s; i++) sigaddset(&def, s[i]); }
    posix_spawnattr_setsigdefault(&at, &def); posix_spawnattr_setsigmask(&at, &none); posix_spawnattr_setpgroup(&at, 0);
#ifdef __APPLE__
    flags |= POSIX_SPAWN_CLOEXEC_DEFAULT;                                /* the child gets 0, 1 and 2 only, not the files of the app */
#endif
    if (cwd) {
      int (*ch)(posix_spawn_file_actions_t *, const char *); *(void **)&ch = dlsym(RTLD_DEFAULT, "posix_spawn_file_actions_addchdir_np");
      if (ch) e = ch(&fa, dir); else { here = open(".", O_RDONLY | O_CLOEXEC); if (here < 0 || chdir(dir)) e = errno; }
    }
    for (int i = 0; i < 3 && !e; i++) {
      if (mode[i] == 0) e = posix_spawn_file_actions_adddup2(&fa, pipes[i][i ? 1 : 0], i);
      else if (mode[i] == 1) e = posix_spawn_file_actions_addopen(&fa, i, "/dev/null", i ? O_WRONLY : O_RDONLY, 0);
      else if (mode[i] == 3 && i == 2) e = posix_spawn_file_actions_adddup2(&fa, 1, 2);
#ifdef __APPLE__
      else { int (*inherit)(posix_spawn_file_actions_t *, int); *(void **)&inherit = dlsym(RTLD_DEFAULT, "posix_spawn_file_actions_addinherit_np"); if (inherit) e = inherit(&fa, i); }
#endif
    }
    if (!e) {
      char **envp = env ? env : environ;
      posix_spawnattr_setflags(&at, flags); e = moc_root_attributes(&at);
      if (!e) e = strchr(prog, '/') ? posix_spawn(&pid, prog, &fa, &at, argv, envp) : posix_spawnp(&pid, prog, &fa, &at, argv, envp);
      if (e) {                                                           /* the attributes cannot be taken back: a new set, as the app */
        posix_spawnattr_destroy(&at); posix_spawnattr_init(&at);
        posix_spawnattr_setsigdefault(&at, &def); posix_spawnattr_setsigmask(&at, &none); posix_spawnattr_setpgroup(&at, 0); posix_spawnattr_setflags(&at, flags);
        e = strchr(prog, '/') ? posix_spawn(&pid, prog, &fa, &at, argv, envp) : posix_spawnp(&pid, prog, &fa, &at, argv, envp);
      }
    }
    if (here >= 0) { if (fchdir(here)) { /* the old folder is gone */ } close(here); }
    posix_spawn_file_actions_destroy(&fa); posix_spawnattr_destroy(&at);
  }
  free(file); free(cwd); strings_free(argv); strings_free(env); strings_free(modes);
  for (int i = 0; i < 3; i++) if (pipes[i][0] >= 0) { int child = i ? 1 : 0; close(pipes[i][child]); if (e) close(pipes[i][!child]); else fcntl(pipes[i][!child], F_SETFL, fcntl(pipes[i][!child], F_GETFL) | O_NONBLOCK); }
  if (e) return number(ctx, -(double)e);
  moc_std_track(pid);
  for (int i = 0; i < 3; i++) if (pipes[i][0] >= 0 && !moc_js_fd(ctx, pipes[i][!(i ? 1 : 0)], 1)) pipes[i][!(i ? 1 : 0)] = -1;
  Val v[4] = {number(ctx, pid), number(ctx, pipes[0][1]), number(ctx, pipes[1][0]), number(ctx, pipes[2][0])};
  return JSObjectMakeArray(ctx, 4, v, NULL);
}
NATIVE(cp_read) {                                                        /* (fd, most) -> length (take) | 0 nothing now | -1 the end | -errno - 1 */
  UNUSED;
  size_t most = (size_t)num(ctx, count, args, 1, 65536);
  if (!room(most)) return number(ctx, -(double)ENOMEM - 1);
  ssize_t n;
  do n = read((int)num(ctx, count, args, 0, -1), res, most); while (n < 0 && errno == EINTR);
  if (n > 0) { res_len = (size_t)n; return number(ctx, (double)n); }
  int e = errno;
  free(res); res = NULL; res_len = 0;
  return number(ctx, n == 0 ? -1 : e == EAGAIN || e == EWOULDBLOCK ? 0 : -(double)e - 1);
}
NATIVE(cp_write) {                                                       /* (fd, bytes, offset) -> written | -errno; 0 with EAGAIN */
  UNUSED;
  size_t n = 0, off = (size_t)num(ctx, count, args, 2, 0);
  const unsigned char *p = bytes(ctx, count, args, 1, &n);
  int fd = (int)num(ctx, count, args, 0, -1);
  if (!p || off > n) return number(ctx, -(double)EINVAL);
  if (off == n) return number(ctx, 0);
  int flags = fcntl(fd, F_GETFL);
  if (flags >= 0 && !(flags & O_NONBLOCK)) fcntl(fd, F_SETFL, flags | O_NONBLOCK);
  void (*old)(int) = signal(SIGPIPE, SIG_IGN);
  ssize_t w;
  do w = write(fd, p + off, n - off); while (w < 0 && errno == EINTR);
  int e = errno;
  signal(SIGPIPE, old);
  return number(ctx, w >= 0 ? (double)w : e == EAGAIN || e == EWOULDBLOCK ? 0 : -(double)e);
}
NATIVE(cp_close) { UNUSED; int fd = (int)num(ctx, count, args, 0, -1); moc_js_fd(ctx, fd, 0); return number(ctx, fd > 2 ? close(fd) : -1); }
NATIVE(cp_wait) {                                                        /* (pid) -> [exit status or -1, signal or 0] | undefined: still running */
  UNUSED;
  int status = 0;
  pid_t pid = (pid_t)num(ctx, count, args, 0, 0), r;
  if (pid <= 0) return undefined(ctx);
  do r = waitpid(pid, &status, WNOHANG); while (r < 0 && errno == EINTR);
  if (r == 0) return undefined(ctx);
  Val v[2] = {number(ctx, r < 0 ? -1 : WIFEXITED(status) ? WEXITSTATUS(status) : -1), number(ctx, r > 0 && WIFSIGNALED(status) ? WTERMSIG(status) : 0)};
  return JSObjectMakeArray(ctx, 2, v, NULL);
}
NATIVE(cp_kill) {                                                        /* (pid, signal) -> 0 | -errno; only processes, never the app (pid < 2) */
  UNUSED;
  pid_t pid = (pid_t)num(ctx, count, args, 0, 0);
  if (pid < 2 || pid == getpid()) return number(ctx, -(double)EPERM);
  return number(ctx, moc_root_kill(pid, (int)num(ctx, count, args, 1, SIGTERM)) ? -(double)errno : 0);
}

/* ---------- Lua ---------- */
/* lua(module, name, json of the arguments) -> json of the results: the function `name` of the Lua module or global table `module` of the running script, called by the dispatcher of
   Lua/compat/jsnode/xxt.js's Lua half (moc_jsmore_lua, below). The script's own coroutine makes the call, as for a Lua function given to JavaScript. */
typedef struct { const char *module, *name, *json; char *out; int failed; } LuaCall;
extern int moc_load_compat_ffi_jsmore(lua_State *L);                                /* ffi_jsmore_embed.c: the chunk of ffi_jsmore.lua */
static const char k_dispatch = 0;
static int lua_run(lua_State *L) {
  LuaCall *c = lua_touserdata(L, 1);
  if (lua_rawgetp(L, LUA_REGISTRYINDEX, &k_dispatch) != LUA_TFUNCTION) {
    lua_pop(L, 1);
    if (moc_load_compat_ffi_jsmore(L) || lua_pcall(L, 0, 2, 0)) { c->out = strdup(lua_tostring(L, -1) ? lua_tostring(L, -1) : "error"); c->failed = 1; return 0; }
    lua_setfield(L, LUA_REGISTRYINDEX, "moc.js.handles");                    /* the objects handed out, by number: ffi_jscanvas.c finds the image of a canvas there */
    lua_pushvalue(L, -1); lua_rawsetp(L, LUA_REGISTRYINDEX, &k_dispatch);
  }
  lua_pushstring(L, c->module); lua_pushstring(L, c->name); lua_pushstring(L, c->json);
  int rc = lua_pcall(L, 3, 1, 0);
  const char *s = luaL_tolstring(L, -1, NULL);
  c->out = strdup(s ? s : ""); c->failed = rc != 0;
  return 0;
}
NATIVE(n_lua) {
  UNUSED;
  char *module = str(ctx, count, args, 0), *name = str(ctx, count, args, 1), *json = str(ctx, count, args, 2);
  LuaCall c = {module ? module : "", name ? name : "", json ? json : "[]", NULL, 1};
  int ran = moc_callback(moc_script_generation(), lua_run, &c, MOC_CB_CALLER, moc_lock_on_main() ? 2000 : -1);
  free(module); free(name); free(json);
  Val v = string(ctx, c.out ? c.out : ran < 0 ? "the script is busy" : "the script is over");
  free(c.out);
  if (c.failed) { *exception = v; return undefined(ctx); }
  return v;
}

#include "ffi_jsrest.h"

void moc_jsmore_host(Ctx ctx, Obj host) {
  static const struct { const char *name; CallFn fn; } fns[] = {
    {"take", n_take}, {"random", c_random}, {"md_size", c_md_size}, {"hash_new", c_hash_new}, {"update", c_update}, {"hash_final", c_hash_final}, {"hash_copy", c_hash_copy}, {"hmac_new", c_hmac_new},
    {"hmac_final", c_hmac_final}, {"pbkdf2", c_pbkdf2}, {"scrypt", c_scrypt}, {"cipher_info", c_cipher_info}, {"cipher_new", c_cipher_new}, {"cipher_update", c_cipher_update}, {"cipher_final", c_cipher_final},
    {"cipher_ctl", c_cipher_ctl}, {"pk_parse", c_pk_parse}, {"pk_info", c_pk_info}, {"pk_params", c_pk_params}, {"pk_export", c_pk_export}, {"pk_sign", c_pk_sign}, {"pk_verify", c_pk_verify}, {"pk_crypt", c_pk_crypt},
    {"pk_generate", c_pk_generate}, {"pk_derive", c_pk_derive}, {"pk_raw", c_pk_raw}, {"pk_getraw", c_pk_getraw}, {"z_run", z_run}, {"z_new", z_new}, {"z_step", z_step}, {"z_params", z_params}, {"z_crc", z_crc}, {"cp_spawn", cp_spawn}, {"cp_read", cp_read}, {"cp_write", cp_write},
    {"cp_close", cp_close}, {"cp_wait", cp_wait}, {"cp_kill", cp_kill}, {"lua", n_lua},
    {"br_new", br_new}, {"br_step", br_step}, {"bn_group", bn_group}, {"bn_modexp", bn_modexp}, {"bn_prime", bn_prime}, {"bn_is_prime", bn_is_prime}, {"x5_parse", x5_parse}, {"x5_info", x5_info}, {"x5_check", x5_check}};
  Obj more = JSObjectMake(ctx, NULL, NULL);
  Str s = JSStringCreateWithUTF8CString("more");
  JSObjectSetProperty(ctx, host, s, more, 0, NULL);
  JSStringRelease(s);
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) { s = JSStringCreateWithUTF8CString(fns[i].name); JSObjectSetProperty(ctx, more, s, JSObjectMakeFunctionWithCallback(ctx, s, fns[i].fn), 0, NULL); JSStringRelease(s); }
  s = JSStringCreateWithUTF8CString("crypto"); JSObjectSetProperty(ctx, more, s, JSValueMakeBoolean(ctx, ossl()), 0, NULL); JSStringRelease(s);
  s = JSStringCreateWithUTF8CString("zlib"); JSObjectSetProperty(ctx, more, s, JSValueMakeBoolean(ctx, z_there()), 0, NULL); JSStringRelease(s);
}
