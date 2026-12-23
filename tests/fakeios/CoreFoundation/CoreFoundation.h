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
void CFRunLoopStop(CFRunLoopRef);
void CFRunLoopWakeUp(CFRunLoopRef);
typedef void *CFRunLoopSourceRef;
typedef struct { CFIndex version; void *info; const void *(*retain)(const void *); void (*release)(const void *); CFStringRef (*copyDescription)(const void *); boolean_t (*equal)(const void *, const void *);
    unsigned long (*hash)(const void *); void (*schedule)(void *, CFRunLoopRef, CFStringRef); void (*cancel)(void *, CFRunLoopRef, CFStringRef); void (*perform)(void *); } CFRunLoopSourceContext;
CFRunLoopSourceRef CFRunLoopSourceCreate(CFAllocatorRef, CFIndex order, CFRunLoopSourceContext *);
void CFRunLoopAddSource(CFRunLoopRef, CFRunLoopSourceRef, CFStringRef);
void CFRunLoopSourceSignal(CFRunLoopSourceRef);
typedef const void *CFArrayRef;
typedef const void *CFNumberRef;
typedef unsigned char Boolean;
enum { kCFNumberSInt64Type = 4 };
CFIndex CFArrayGetCount(CFArrayRef);
const void *CFArrayGetValueAtIndex(CFArrayRef, CFIndex);
Boolean CFNumberGetValue(CFNumberRef, int type, void *out);
