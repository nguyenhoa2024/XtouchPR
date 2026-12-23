/* Header GIẢ LẬP tối thiểu (tests/hidlogic.c) — KHÔNG phải CoreFoundation thật. */
#include <stdint.h>
#include <stddef.h>
typedef const void *CFAllocatorRef;
typedef const void *CFTypeRef;
extern CFAllocatorRef kCFAllocatorDefault;
void CFRelease(CFTypeRef);
typedef int boolean_t;
typedef long CFIndex;
typedef const void *CFStringRef;
typedef void *CFRunLoopRef;
extern CFStringRef kCFRunLoopDefaultMode;
CFRunLoopRef CFRunLoopGetMain(void);
CFRunLoopRef CFRunLoopGetCurrent(void);
void CFRunLoopRun(void);
typedef const void *CFArrayRef;
typedef const void *CFNumberRef;
typedef unsigned char Boolean;
enum { kCFNumberSInt64Type = 4 };
CFIndex CFArrayGetCount(CFArrayRef);
const void *CFArrayGetValueAtIndex(CFArrayRef, CFIndex);
Boolean CFNumberGetValue(CFNumberRef, int type, void *out);
