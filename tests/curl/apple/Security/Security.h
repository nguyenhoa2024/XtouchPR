/* As CoreFoundation.h beside it: the declarations of Apple's Security framework that moc_curl.c uses. */
#pragma once
#include <CoreFoundation/CoreFoundation.h>
typedef int32_t OSStatus; enum { errSecSuccess = 0 };
typedef struct __SecTrust *SecTrustRef; typedef const struct __SecPolicy *SecPolicyRef; typedef const struct __SecCertificate *SecCertificateRef;
SecPolicyRef SecPolicyCreateSSL(Boolean server, CFStringRef hostname);
SecCertificateRef SecCertificateCreateWithData(CFAllocatorRef allocator, CFDataRef data);
OSStatus SecTrustCreateWithCertificates(CFTypeRef certificates, CFTypeRef policies, SecTrustRef *trust);
bool SecTrustEvaluateWithError(SecTrustRef trust, CFErrorRef *error);
