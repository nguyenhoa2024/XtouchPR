/* Header GIẢ LẬP tối thiểu (tests/hidlogic.c) — KHÔNG phải CoreFoundation thật. */
#include <stdint.h>
#include <stddef.h>
typedef const void *CFAllocatorRef;
typedef const void *CFTypeRef;
extern CFAllocatorRef kCFAllocatorDefault;
void CFRelease(CFTypeRef);
typedef int boolean_t;
