/* The few declarations of Apple's CoreFoundation that third_party/curl/port/moc_curl.c uses, from the public documentation: for tests/darwin-headers.sh and tests/darwin_link.py only. */
#pragma once
#include <stdbool.h>
#include <stdint.h>
typedef unsigned char Boolean; typedef long CFIndex; typedef uint32_t CFStringEncoding;
typedef const void *CFTypeRef; typedef const struct __CFAllocator *CFAllocatorRef; typedef const struct __CFString *CFStringRef; typedef const struct __CFData *CFDataRef; typedef struct __CFArray *CFMutableArrayRef; typedef struct __CFError *CFErrorRef;
typedef struct { CFIndex version; const void *retain, *release, *copyDescription, *equal; } CFArrayCallBacks;
extern const CFArrayCallBacks kCFTypeArrayCallBacks;
enum { kCFStringEncodingUTF8 = 0x08000100 };
void CFRelease(CFTypeRef cf);
CFMutableArrayRef CFArrayCreateMutable(CFAllocatorRef allocator, CFIndex capacity, const CFArrayCallBacks *callBacks);
void CFArrayAppendValue(CFMutableArrayRef array, const void *value);
CFDataRef CFDataCreate(CFAllocatorRef allocator, const uint8_t *bytes, CFIndex length);
CFStringRef CFStringCreateWithCString(CFAllocatorRef alloc, const char *cStr, CFStringEncoding encoding);
Boolean CFStringGetCString(CFStringRef string, char *buffer, CFIndex bufferSize, CFStringEncoding encoding);
CFStringRef CFErrorCopyDescription(CFErrorRef err);
