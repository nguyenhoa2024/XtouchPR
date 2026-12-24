/* See moc_curl.h. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include "moc_curl.h"
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <time.h>
#include "mbedtls/platform_util.h"
#include "mbedtls/x509_crt.h"
#ifdef __APPLE__
#include <pthread.h>
#include <stdatomic.h>
#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#endif
#include "mocpath.h"                                                    /* after every system header */

int (*moc_curl_should_stop)(void);
static long long now_ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (long long)t.tv_sec * 1000 + t.tv_nsec / 1000000; }
int moc_curl_poll(struct pollfd *fds, unsigned int n, int ms) {
    if (!moc_curl_should_stop || (ms >= 0 && ms <= MOC_CURL_SLICE_MS)) return poll(fds, n, ms);
    for (long long end = ms < 0 ? -1 : now_ms() + ms;;) {
        long long left = end < 0 ? MOC_CURL_SLICE_MS : end - now_ms(); if (left < 0) left = 0;
        int r = poll(fds, n, left > MOC_CURL_SLICE_MS ? MOC_CURL_SLICE_MS : (int)left);
        if (r || moc_curl_should_stop() || (end >= 0 && now_ms() >= end)) return r;
    }
}
int moc_curl_wait(long long ms) {                                       /* poll() without descriptors is not reliable on Apple systems */
    for (long long end = now_ms() + ms;;) {
        long long left = end - now_ms(); if (left <= 0 || MOC_CURL_STOPPING()) return 0;
        if (moc_curl_should_stop && left > MOC_CURL_SLICE_MS) left = MOC_CURL_SLICE_MS;
        struct timeval t = {(time_t)(left / 1000), (int)(left % 1000) * 1000}; if (select(0, NULL, NULL, NULL, &t)) return -1;
    }
}
const char *moc_curl_path(const char *p, char *buf) { return moc_path_map(p, buf); }
unsigned char *moc_curl_slurp(const char *path, size_t *n) {
    FILE *f = fopen(path, "rb"); if (!f) return NULL;
    unsigned char *p = NULL; size_t cap = 0, len = 0;
    for (;;) {
        if (len + 1 >= cap) { size_t more = cap ? cap * 2 : 8192; unsigned char *q = more > 32u << 20 ? NULL : malloc(more); if (!q) { fclose(f); moc_curl_release(p, len); errno = ENOMEM; return NULL; } if (p) memcpy(q, p, len); moc_curl_release(p, len); p = q; cap = more; }
        size_t r = fread(p + len, 1, cap - len - 1, f); if (!r) break; len += r;
    }
    int bad = ferror(f); fclose(f); if (bad) { moc_curl_release(p, len); errno = EIO; return NULL; }
    p[len] = 0; *n = len + 1; return p;
}
void moc_curl_release(unsigned char *p, size_t n) { if (p) { mbedtls_platform_zeroize(p, n); free(p); } }

#ifdef __APPLE__
typedef struct { SecTrustRef trust; atomic_int users, done; int good; char why[256]; } Job;
static void leave(Job *j) { if (atomic_fetch_sub(&j->users, 1) == 1) { CFRelease(j->trust); free(j); } }
static void *evaluate(void *p) {
    Job *j = p; CFErrorRef e = NULL; j->good = SecTrustEvaluateWithError(j->trust, &e);
    if (e) { CFStringRef s = CFErrorCopyDescription(e); if (s) { if (!CFStringGetCString(s, j->why, sizeof j->why, kCFStringEncodingUTF8)) j->why[0] = 0; CFRelease(s); } CFRelease(e); }
    atomic_store(&j->done, 1); leave(j); return NULL;
}
int moc_curl_trust(const unsigned char *const *der, const size_t *len, int n, const char *host, long long ms, char *why, size_t cap) {
    int r = MOC_TRUST_MEMORY; SecPolicyRef policy = NULL; CFStringRef name = NULL; Job *j = NULL; long long end = ms > 0 ? now_ms() + ms : 0;
    CFMutableArrayRef chain = CFArrayCreateMutable(NULL, n, &kCFTypeArrayCallBacks); snprintf(why, cap, "%s", "out of memory");
    if (!chain || (host && !(name = CFStringCreateWithCString(NULL, host, kCFStringEncodingUTF8))) || !(policy = SecPolicyCreateSSL(true, name)) || !(j = calloc(1, sizeof *j))) goto out;
    for (int i = 0; i < n; i++) {
        CFDataRef d = CFDataCreate(NULL, der[i], (CFIndex)len[i]); if (!d) goto out;
        SecCertificateRef c = SecCertificateCreateWithData(NULL, d); CFRelease(d);
        if (c) { CFArrayAppendValue(chain, c); CFRelease(c); } else if (!i) { r = MOC_TRUST_NO; snprintf(why, cap, "%s", "the system cannot read the certificate"); goto out; }
    }
    if (SecTrustCreateWithCertificates(chain, policy, &j->trust) != errSecSuccess || !j->trust) goto out;
    atomic_init(&j->users, 2); atomic_init(&j->done, 0);
    pthread_attr_t a; pthread_t t; pthread_attr_init(&a); pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED); int bad = pthread_create(&t, &a, evaluate, j); pthread_attr_destroy(&a);
    if (bad) { CFRelease(j->trust); goto out; }
    for (long pause = 1; !atomic_load(&j->done); pause = pause < 16 ? pause * 2 : 20) {
        if (MOC_CURL_STOPPING()) { r = MOC_TRUST_STOP; break; }
        if (end && now_ms() >= end) { r = MOC_TRUST_TIME; break; }
        nanosleep(&(struct timespec){0, pause * 1000000L}, NULL);
    }
    if (atomic_load(&j->done)) { r = j->good ? MOC_TRUST_YES : MOC_TRUST_NO; snprintf(why, cap, "%s", j->why); }
    leave(j); j = NULL;
out:
    free(j); if (policy) CFRelease(policy); if (name) CFRelease(name); if (chain) CFRelease(chain);
    return r;
}
#else
int moc_curl_trust(const unsigned char *const *der, const size_t *len, int n, const char *host, long long ms, char *why, size_t cap) {
    mbedtls_x509_crt chain, store; uint32_t flags = 0; const char *file = getenv("MOC_CURL_TRUST"); int r = 0; (void)ms;
    mbedtls_x509_crt_init(&chain); mbedtls_x509_crt_init(&store);
    for (int i = 0; i < n && !r; i++) r = mbedtls_x509_crt_parse_der(&chain, der[i], len[i]);
    if (file && !r) r = mbedtls_x509_crt_parse_file(&store, file);
    if (!r) r = mbedtls_x509_crt_verify(&chain, &store, NULL, host, &flags, NULL, NULL);
    if (r) { if (!file) snprintf(why, cap, "%s", "this build has no trust store"); else mbedtls_x509_crt_verify_info(why, cap, "", flags); }
    mbedtls_x509_crt_free(&chain); mbedtls_x509_crt_free(&store); return r ? MOC_TRUST_NO : MOC_TRUST_YES;
}
#endif
