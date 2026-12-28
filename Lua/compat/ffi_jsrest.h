/* ffi_jsrest.h: part of ffi_jsmore.c (it uses its helpers): host.more functions for Brotli, classic Diffie-Hellman, primes and X.509 certificates of the jscore runtime. A failure is a text or
   [code, text], never a made-up result.
     Brotli (third_party/brotli, compiled by brotli_*.c): br_new(compress, [parameter, value, ...]) -> h  br_step(h, bytes, operation 0 process 1 flush 2 finish, most) -> length (take) | [code, text]
     numbers, big endian bytes: bn_group(modp number) -> length  bn_modexp(base, exponent, modulus) -> length  bn_prime(bits, safe, add, rem) -> length  bn_is_prime(bytes, checks) -> 1 0 or a text
     certificates, DER: x5_parse(PEM or DER) -> length of the DER  x5_info(der) -> [subject, issuer, alternative names, information access, from, to, serial, is a CA, key usage OIDs]
       x5_check(der, kind, bytes) -> 1 0: kind "host" "email" "ip" (text), "issuer" (its DER), "verify" (a SubjectPublicKeyInfo) */
#include "../../third_party/brotli/c/include/brotli/decode.h"
#include "../../third_party/brotli/c/include/brotli/encode.h"

/* ---------- Brotli ---------- */
typedef struct { BrotliEncoderState *enc; BrotliDecoderState *dec; int ended, hinted; size_t slice; } BrStream;     /* slice: bytes in one call of the encoder, so that Stop is seen between them */
static void br_free(void *p) { BrStream *b = p; if (b->enc) BrotliEncoderDestroyInstance(b->enc); if (b->dec) BrotliDecoderDestroyInstance(b->dec); free(b); }
NATIVE(br_new) {
  UNUSED;
  int pack = (int)num(ctx, count, args, 0, 0);
  size_t n = 0;
  BrStream *b = calloc(1, sizeof *b);
  if (!b) return z_error(ctx, -4, "not enough memory");
  if (pack) b->enc = BrotliEncoderCreateInstance(NULL, NULL, NULL); else b->dec = BrotliDecoderCreateInstance(NULL, NULL, NULL);
  if (!b->enc && !b->dec) { free(b); return z_error(ctx, -4, "not enough memory"); }
  char **list = strings(ctx, count > 1 ? args[1] : NULL, &n);
  int ok = 1;
  b->slice = 65536;
  for (size_t i = 0; i + 1 < n && ok; i += 2) {
    int key = atoi(list[i]); uint32_t value = (uint32_t)strtoul(list[i + 1], NULL, 10);
    ok = pack ? BrotliEncoderSetParameter(b->enc, (BrotliEncoderParameter)key, value) : BrotliDecoderSetParameter(b->dec, (BrotliDecoderParameter)key, value);
    if (key == BROTLI_PARAM_QUALITY && value < 2) b->slice = 1u << 24;         /* these two cut the text where a call ends */
    if (key == BROTLI_PARAM_SIZE_HINT && value) b->hinted = 1;
  }
  strings_free(list);
  if (!ok) { br_free(b); return z_error(ctx, -2, "Initialization failed"); }
  return handle_new(ctx, H_BROTLI, b, 0);
}
NATIVE(br_step) {
  UNUSED;
  Handle *h = handle(ctx, count, args, 0, H_BROTLI);
  size_t n = 0, len = 0, cap;
  const uint8_t *p = bytes(ctx, count, args, 1, &n);
  int op = (int)num(ctx, count, args, 2, 0);
  double most = num(ctx, count, args, 3, 2147483647.0);
  if (!h) return z_error(ctx, -2, "the stream is closed");
  BrStream *b = h->p;
  const char *why = NULL;
  int code = 0;
  cap = b->enc ? n / 2 + 1024 : n * 4 + 1024;
  uint8_t *out = malloc(cap);
  if (b->enc && n > b->slice && !b->hinted) BrotliEncoderSetParameter(b->enc, BROTLI_PARAM_SIZE_HINT, (uint32_t)(n < 1u << 30 ? n : 1u << 30));      /* what the encoder takes from a first call with everything */
  b->hinted = 1;
  while (out) {
    if (len == cap) {
      if ((double)cap > most) { code = -5; why = "TOOBIG"; break; }
      uint8_t *more = cap < Z_MOST ? realloc(out, cap * 2) : NULL;
      if (!more) { free(out); out = NULL; break; }
      out = more; cap *= 2;
    }
    if (moc_host_should_stop()) { code = -5; why = "stopped"; break; }
    size_t left = cap - len > Z_PART ? Z_PART : cap - len, room_ = left, most_in = n > b->slice ? b->slice : n, in = most_in; uint8_t *to = out + len;
    if (b->enc) {
      if (b->ended) break;
      if (!BrotliEncoderCompressStream(b->enc, most_in < n ? BROTLI_OPERATION_PROCESS : op == 2 ? BROTLI_OPERATION_FINISH : op == 1 ? BROTLI_OPERATION_FLUSH : BROTLI_OPERATION_PROCESS, &in, &p, &left, &to, NULL)) { code = -2; why = "Compression failed"; break; }
      len += room_ - left; n -= most_in - in;
      if (op == 2 && BrotliEncoderIsFinished(b->enc)) { b->ended = 1; break; }
      if (!n && !BrotliEncoderHasMoreOutput(b->enc) && op != 2) break;
    } else {
      if (b->ended) break;                                                 /* bytes after the end are not looked at */
      BrotliDecoderResult r = BrotliDecoderDecompressStream(b->dec, &n, &p, &left, &to, NULL);
      len += room_ - left;
      if (r == BROTLI_DECODER_RESULT_ERROR) { code = BrotliDecoderGetErrorCode(b->dec); why = BrotliDecoderErrorString((BrotliDecoderErrorCode)code); break; }
      if (r == BROTLI_DECODER_RESULT_SUCCESS) { b->ended = 1; break; }
      if (r == BROTLI_DECODER_RESULT_NEEDS_MORE_INPUT) { if (op == 2) { code = 1; why = "incomplete"; } break; }
    }
  }
  if (out && !why && (double)len > most) { code = -5; why = "TOOBIG"; }
  Val v = !out ? z_error(ctx, -4, "not enough memory") : why ? z_error(ctx, code, why) : give(ctx, out, len);
  free(out);
  return v;
}

/* ---------- numbers and certificates: more of OpenSSL ---------- */
#define MOC_OSSL2(X) \
  X(void *, BN_new, BN_new, (void)) X(void, BN_free, BN_free, (void *)) X(void *, BN_bin2bn, BN_bin2bn, (const unsigned char *, int, void *)) X(void *, BN_CTX_new, BN_CTX_new, (void)) X(void, BN_CTX_free, BN_CTX_free, (void *)) \
  X(int, BN_mod_exp, BN_mod_exp, (void *, const void *, const void *, const void *, void *)) X(int, BN_generate_prime_ex, BN_generate_prime_ex, (void *, int, int, const void *, const void *, void *)) \
  X(void *, BN_GENCB_new, BN_GENCB_new, (void)) X(void, BN_GENCB_free, BN_GENCB_free, (void *)) X(void, BN_GENCB_set, BN_GENCB_set, (void *, int (*)(int, int, void *), void *)) \
  X(int, BN_is_prime_ex, BN_is_prime_ex, (const void *, int, void *, void *)) X(int, BN_is_zero, BN_is_zero, (const void *)) \
  X(void *, BN_get_rfc2409_prime_768, BN_get_rfc2409_prime_768, (void *)) X(void *, BN_get_rfc2409_prime_1024, BN_get_rfc2409_prime_1024, (void *)) X(void *, BN_get_rfc3526_prime_1536, BN_get_rfc3526_prime_1536, (void *)) \
  X(void *, BN_get_rfc3526_prime_2048, BN_get_rfc3526_prime_2048, (void *)) X(void *, BN_get_rfc3526_prime_3072, BN_get_rfc3526_prime_3072, (void *)) X(void *, BN_get_rfc3526_prime_4096, BN_get_rfc3526_prime_4096, (void *)) \
  X(void *, BN_get_rfc3526_prime_6144, BN_get_rfc3526_prime_6144, (void *)) X(void *, BN_get_rfc3526_prime_8192, BN_get_rfc3526_prime_8192, (void *)) \
  X(void *, d2i_X509, d2i_X509, (void **, const unsigned char **, long)) X(int, i2d_X509_bio, i2d_X509_bio, (void *, void *)) X(void *, X509_get_subject_name, X509_get_subject_name, (const void *)) \
  X(void *, X509_get_issuer_name, X509_get_issuer_name, (const void *)) X(int, X509_NAME_print_ex, X509_NAME_print_ex, (void *, const void *, int, unsigned long)) X(const void *, X509_get0_notBefore, X509_get0_notBefore, (const void *)) \
  X(const void *, X509_get0_notAfter, X509_get0_notAfter, (const void *)) X(int, ASN1_TIME_print, ASN1_TIME_print, (void *, const void *)) X(void *, X509_get_serialNumber, X509_get_serialNumber, (void *)) \
  X(int, i2a_ASN1_INTEGER, i2a_ASN1_INTEGER, (void *, const void *)) X(int, X509_get_ext_by_NID, X509_get_ext_by_NID, (const void *, int, int)) X(void *, X509_get_ext, X509_get_ext, (const void *, int)) \
  X(int, X509V3_EXT_print, X509V3_EXT_print, (void *, void *, unsigned long, int)) X(void *, X509_get_ext_d2i, X509_get_ext_d2i, (const void *, int, int *, int *)) X(int, X509_check_ca, X509_check_ca, (void *)) \
  X(int, X509_check_host, X509_check_host, (void *, const char *, size_t, unsigned, char **)) X(int, X509_check_email, X509_check_email, (void *, const char *, size_t, unsigned)) X(int, X509_check_ip_asc, X509_check_ip_asc, (void *, const char *, unsigned)) \
  X(int, X509_check_issued, X509_check_issued, (void *, void *)) X(int, X509_verify, X509_verify, (void *, void *)) X(int, OPENSSL_sk_num, OPENSSL_sk_num, (const void *)) X(void *, OPENSSL_sk_value, OPENSSL_sk_value, (const void *, int)) \
  X(void, OPENSSL_sk_pop_free, OPENSSL_sk_pop_free, (void *, void (*)(void *))) X(void, ASN1_OBJECT_free, ASN1_OBJECT_free, (void *)) X(int, OBJ_obj2txt, OBJ_obj2txt, (char *, int, const void *, int))
MOC_OSSL2(DECLARE)
#if defined(__APPLE__)
MOC_OSSL2(EXTERN)
#endif
static int ossl2(void) {
  static int state;
  if (!ossl()) return 0;
  if (state) return state > 0;
#if defined(__APPLE__)
  MOC_OSSL2(LOAD)
  state = 1;
#else
  const char *own = getenv("MOC_LIBCRYPTO"); void *h = own && *own ? dlopen(own, RTLD_NOW) : dlopen("libcrypto.so.3", RTLD_NOW);
  if (!h) h = dlopen("libcrypto.so.1.1", RTLD_NOW);
  state = h ? 1 : -1;
  MOC_OSSL2(LOAD)
#endif
  return state > 0;
}
#define NO_OSSL string(ctx, "crypto is not available")
static Val give_bn(Ctx ctx, const void *n) {
  size_t len = (size_t)(o_BN_num_bits(n) + 7) / 8;
  if (!room(len)) return string(ctx, "not enough memory");
  if (len) o_BN_bn2bin(n, res);
  return number(ctx, (double)len);
}
static void *bn_arg(Ctx ctx, size_t count, const Val args[], size_t i) { size_t n = 0; const unsigned char *p = bytes(ctx, count, args, i, &n); return p && n < 65536 ? o_BN_bin2bn(p, (int)n, NULL) : NULL; }
NATIVE(bn_group) {
  UNUSED;
  void *(*get)(void *) = NULL;
  if (!ossl2()) return NO_OSSL;
  switch ((int)num(ctx, count, args, 0, 0)) {
    case 1: get = o_BN_get_rfc2409_prime_768; break; case 2: get = o_BN_get_rfc2409_prime_1024; break; case 5: get = o_BN_get_rfc3526_prime_1536; break; case 14: get = o_BN_get_rfc3526_prime_2048; break;
    case 15: get = o_BN_get_rfc3526_prime_3072; break; case 16: get = o_BN_get_rfc3526_prime_4096; break; case 17: get = o_BN_get_rfc3526_prime_6144; break; case 18: get = o_BN_get_rfc3526_prime_8192; break;
  }
  void *p = get ? get(NULL) : NULL;
  if (!p) return string(ctx, "unknown group");
  Val v = give_bn(ctx, p);
  o_BN_free(p);
  return v;
}
NATIVE(bn_modexp) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  size_t en, mn; bytes(ctx, count, args, 1, &en); bytes(ctx, count, args, 2, &mn);
  if (mn > 2048 || en > 8192) return string(ctx, "modulus too large");       /* OpenSSL's own Diffie-Hellman stops at 10000 bits; more would take minutes that nothing can end */
  void *b = bn_arg(ctx, count, args, 0), *e = bn_arg(ctx, count, args, 1), *m = bn_arg(ctx, count, args, 2), *r = o_BN_new(), *c = o_BN_CTX_new();
  Val v = b && e && m && r && c && !o_BN_is_zero(m) && o_BN_mod_exp(r, b, e, m, c) == 1 ? give_bn(ctx, r) : oerr(ctx, "bad numbers");
  if (b) o_BN_free(b);
  if (e) o_BN_free(e);
  if (m) o_BN_free(m);
  if (r) o_BN_free(r);
  if (c) o_BN_CTX_free(c);
  return v;
}
static int prime_goes_on(int a, int b, void *cb) { (void)a; (void)b; (void)cb; return !moc_host_should_stop(); }
NATIVE(bn_prime) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  void *cb = o_BN_GENCB_new(), *r = cb ? o_BN_new() : NULL, *add = bn_arg(ctx, count, args, 2), *rem = bn_arg(ctx, count, args, 3);
  if (cb) o_BN_GENCB_set(cb, prime_goes_on, NULL);
  Val v = r && o_BN_generate_prime_ex(r, (int)num(ctx, count, args, 0, 0), num(ctx, count, args, 1, 0) != 0, add, rem, cb) == 1 ? give_bn(ctx, r) : oerr(ctx, "no prime");
  if (cb) o_BN_GENCB_free(cb);
  if (r) o_BN_free(r);
  if (add) o_BN_free(add);
  if (rem) o_BN_free(rem);
  return v;
}
NATIVE(bn_is_prime) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  void *p = bn_arg(ctx, count, args, 0), *c = o_BN_CTX_new(), *cb = o_BN_GENCB_new();
  if (cb) o_BN_GENCB_set(cb, prime_goes_on, NULL);
  int r = p && c && cb ? o_BN_is_prime_ex(p, (int)num(ctx, count, args, 1, 0), c, cb) : -1;
  if (cb) o_BN_GENCB_free(cb);
  if (p) o_BN_free(p);
  if (c) o_BN_CTX_free(c);
  return r < 0 ? oerr(ctx, "bad number") : number(ctx, r);
}
static void *x5_arg(Ctx ctx, size_t count, const Val args[], size_t i) { size_t n = 0; const unsigned char *p = bytes(ctx, count, args, i, &n); return p && n ? o_d2i_X509(NULL, &p, (long)n) : NULL; }
static size_t bio_data(void *bio, char **p) { return (size_t)o_BIO_ctrl(bio, 3 /* BIO_CTRL_INFO */, 0, p); }
static Val bio_text(Ctx ctx, void *bio) {                                  /* what was written, as a text; the BIO is freed */
  char *p = NULL; size_t n = bio_data(bio, &p); char *s = malloc(n + 1);
  if (s) { if (n) memcpy(s, p, n); s[n] = 0; }
  Val v = string(ctx, s); free(s); o_BIO_free(bio);
  return v;
}
NATIVE(x5_parse) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  size_t n = 0;
  const unsigned char *p = bytes(ctx, count, args, 0, &n), *q = p;
  if (!p || !n || n > 0x1000000) return string(ctx, "no certificate");
  void *in = o_BIO_new_mem_buf(p, (int)n), *x = in ? o_PEM_read_bio_X509(in, NULL, NULL, NULL) : NULL;
  if (in) o_BIO_free(in);
  if (!x) x = o_d2i_X509(NULL, &q, (long)n);
  if (!x) return oerr(ctx, "no certificate");
  o_ERR_clear_error();
  void *b = o_BIO_new(o_BIO_s_mem()); char *d = NULL;
  Val v = b && o_i2d_X509_bio(b, x) == 1 ? (n = bio_data(b, &d), give(ctx, d, n)) : oerr(ctx, "no certificate");
  if (b) o_BIO_free(b);
  o_X509_free(x);
  return v;
}
NATIVE(x5_info) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  void *x = x5_arg(ctx, count, args, 0), *b[7];
  if (!x) return oerr(ctx, "no certificate");
  for (int i = 0; i < 7; i++) if (!(b[i] = o_BIO_new(o_BIO_s_mem()))) { while (i--) o_BIO_free(b[i]); o_X509_free(x); return string(ctx, "not enough memory"); }
  unsigned long flags = 1 | 2 | 0x10 | (4ul << 16);                        /* ASN1_STRFLGS_ESC_2253 | ESC_CTRL | UTF8_CONVERT | XN_FLAG_SEP_MULTILINE */
  o_X509_NAME_print_ex(b[0], o_X509_get_subject_name(x), 0, flags); o_X509_NAME_print_ex(b[1], o_X509_get_issuer_name(x), 0, flags);
  static const int nids[2] = {85, 177};                                    /* NID_subject_alt_name, NID_info_access */
  for (int i = 0; i < 2; i++) { int at = o_X509_get_ext_by_NID(x, nids[i], -1); if (at >= 0) o_X509V3_EXT_print(b[2 + i], o_X509_get_ext(x, at), 0, 0); }
  o_ASN1_TIME_print(b[4], o_X509_get0_notBefore(x)); o_ASN1_TIME_print(b[5], o_X509_get0_notAfter(x)); o_i2a_ASN1_INTEGER(b[6], o_X509_get_serialNumber(x));
  Val v[9];
  for (int i = 0; i < 7; i++) v[i] = bio_text(ctx, b[i]);
  v[7] = number(ctx, o_X509_check_ca(x) == 1);
  char all[1024] = ""; size_t used = 0;
  void *eku = o_X509_get_ext_d2i(x, 126 /* NID_ext_key_usage */, NULL, NULL);
  if (eku) {
    for (int i = 0, n = o_OPENSSL_sk_num(eku); i < n && used < sizeof all - 100; i++) { char one[90]; if (o_OBJ_obj2txt(one, sizeof one, o_OPENSSL_sk_value(eku, i), 1) > 0) used += (size_t)snprintf(all + used, sizeof all - used, "%s%s", used ? " " : "", one); }
    o_OPENSSL_sk_pop_free(eku, o_ASN1_OBJECT_free);
  }
  v[8] = string(ctx, all);
  o_ERR_clear_error();
  o_X509_free(x);
  return JSObjectMakeArray(ctx, 9, v, NULL);
}
NATIVE(x5_check) {
  UNUSED;
  if (!ossl2()) return NO_OSSL;
  void *x = x5_arg(ctx, count, args, 0);
  char *kind = str(ctx, count, args, 1), *text = count > 2 && JSValueGetType(ctx, args[2]) != 5 ? str(ctx, count, args, 2) : NULL;
  int r = -1;
  if (x && kind) {
    if (text && !strcmp(kind, "host")) r = o_X509_check_host(x, text, strlen(text), (unsigned)num(ctx, count, args, 3, 0), NULL);
    else if (text && !strcmp(kind, "email")) r = o_X509_check_email(x, text, strlen(text), (unsigned)num(ctx, count, args, 3, 0));
    else if (text && !strcmp(kind, "ip")) r = o_X509_check_ip_asc(x, text, 0);
    else if (!strcmp(kind, "issuer")) { void *y = x5_arg(ctx, count, args, 2); r = y ? o_X509_check_issued(y, x) == 0 : -1; if (y) o_X509_free(y); }
    else if (!strcmp(kind, "verify")) { size_t n = 0; const unsigned char *p = bytes(ctx, count, args, 2, &n); void *k = p ? o_d2i_PUBKEY(NULL, &p, (long)n) : NULL; r = k ? o_X509_verify(x, k) == 1 : -1; if (k) o_EVP_PKEY_free(k); }
  }
  free(kind); free(text);
  if (x) o_X509_free(x);
  o_ERR_clear_error();
  return number(ctx, r);
}
