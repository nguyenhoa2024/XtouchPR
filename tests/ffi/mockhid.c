/* HID events for tests/ffi/hid.lua (Linux): the functions of IOKit that Lua/compat/ffi_system.c looks up, with the field numbers of Apple's open source IOHIDFamily (field = type << 16 | index). They keep what they
   are given, so that a test sees whether every argument arrives in its place; real behaviour is checked on a device by tests/device/ffi_check.lua. */
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
typedef void *P; typedef long Index; typedef unsigned char Bool;
typedef struct Event { uint32_t type, flags, options; uint64_t time, sender; double f[64]; struct Event *parent; P children; void *data; Index size; } Event;
extern P CFArrayCreateMutable(P, Index, P), CFStringCreateWithCString(P, const char *, uint32_t), kCFAllocatorDefault;
extern void CFArrayAppendValue(P, const void *), CFArrayRemoveValueAtIndex(P, Index); extern Index CFArrayGetCount(P); extern const void *CFArrayGetValueAtIndex(P, Index);
static Event *make(uint32_t type, uint64_t time, uint32_t options) { Event *e = calloc(1, sizeof *e); e->type = type; e->time = time; e->options = options; return e; }
P IOHIDEventCreateKeyboardEvent(P a, uint64_t time, uint32_t page, uint32_t usage, Bool down, uint32_t options) { (void)a; Event *e = make(3, time, options); e->f[0] = page; e->f[1] = usage; e->f[2] = down; return e; }
P IOHIDEventCreateDigitizerEvent(P a, uint64_t time, uint32_t kind, uint32_t index, uint32_t identity, uint32_t mask, uint32_t buttons, double x, double y, double z, double pressure, double barrel, Bool range, Bool touch, uint32_t options) {
    (void)a; Event *e = make(11, time, options); double v[] = {x, y, z, buttons, kind, index, identity, mask, range, touch, pressure, barrel}; memcpy(e->f, v, sizeof v); return e; }
P IOHIDEventCreateDigitizerFingerEventWithQuality(P a, uint64_t time, uint32_t index, uint32_t identity, uint32_t mask, double x, double y, double z, double pressure, double twist, double minor, double major, double quality, double density, double irregularity, Bool range, Bool touch, uint32_t options) {
    (void)a; Event *e = make(11, time, options); double v[] = {x, y, z, 0, 2, index, identity, mask, range, touch, pressure, 0, twist, 0, 0, 0, 0, 0, 0, quality, density, irregularity, major, minor}; memcpy(e->f, v, sizeof v); return e; }
void IOHIDEventAppendEvent(Event *e, Event *child, uint32_t options) { (void)options; if (!e->children) e->children = CFArrayCreateMutable(NULL, 0, NULL); CFArrayAppendValue(e->children, child); child->parent = e; }
void IOHIDEventRemoveEvent(Event *e, Event *child, uint32_t options) { (void)options; for (Index i = e->children ? CFArrayGetCount(e->children) : 0; i-- > 0;) if (CFArrayGetValueAtIndex(e->children, i) == child) { CFArrayRemoveValueAtIndex(e->children, i); child->parent = NULL; } }
P IOHIDEventGetChildren(Event *e) { return e->children; }
P IOHIDEventGetParent(Event *e) { return e->parent; }
uint32_t IOHIDEventGetType(Event *e) { return e->type; }
uint32_t IOHIDEventGetEventFlags(Event *e) { return e->flags; }
void IOHIDEventSetEventFlags(Event *e, uint32_t v) { e->flags = v; }
uint64_t IOHIDEventGetSenderID(Event *e) { return e->sender; }
void IOHIDEventSetSenderID(Event *e, uint64_t v) { e->sender = v; }
uint64_t IOHIDEventGetTimeStamp(Event *e) { return e->time; }
void IOHIDEventSetTimeStamp(Event *e, uint64_t v) { e->time = v; }
static double *field(Event *e, uint32_t f) { static double none; none = 0; return f >> 16 == e->type && (f & 0xffff) < 64 ? &e->f[f & 0xffff] : &none; }
/* option 1 << 1 stands for "absolute" here: it must reach the function */
double IOHIDEventGetFloatValueWithOptions(Event *e, uint32_t f, uint32_t options) { return *field(e, f) + options * 1000.0; }
double IOHIDEventGetFloatValue(Event *e, uint32_t f) { return *field(e, f); }
Index IOHIDEventGetIntegerValueWithOptions(Event *e, uint32_t f, uint32_t options) { return (Index)*field(e, f) + options * 1000; }
Index IOHIDEventGetIntegerValue(Event *e, uint32_t f) { return (Index)*field(e, f); }
void IOHIDEventSetFloatValue(Event *e, uint32_t f, double v) { *field(e, f) = v; }
void IOHIDEventSetFloatValueWithOptions(Event *e, uint32_t f, double v, uint32_t options) { *field(e, f) = v + options * 1000.0; }
void IOHIDEventSetIntegerValue(Event *e, uint32_t f, Index v) { *field(e, f) = (double)v; }
void IOHIDEventSetIntegerValueWithOptions(Event *e, uint32_t f, Index v, uint32_t options) { *field(e, f) = (double)(v + options * 1000); }
void IOHIDEventSetAttributeData(Event *e, const void *p, Index n) { free(e->data); e->data = malloc(n ? (size_t)n : 1); memcpy(e->data, p, (size_t)n); e->size = n; }
const void *IOHIDEventGetAttributeDataPtr(Event *e) { return e->data; }
Index IOHIDEventGetAttributeDataLength(Event *e) { return e->size; }
/* the client is a real object of Core Foundation: it is released by its owner */
typedef void (*Call)(P target, P refcon, P service, P event);
static Call called; static P called_with;
P IOHIDEventSystemClientCreate(P a) { (void)a; return CFStringCreateWithCString(NULL, "client", 0x08000100); }
typedef struct { Call f; P with, client; Event *e; } Sent;
static void *arrive(void *p) { Sent *s = p; s->f(NULL, s->with, s->client, s->e); free(s); return NULL; }      /* as on a phone: never from inside the call that sends */
void IOHIDEventSystemClientDispatchEvent(P client, Event *e) {
  e->flags |= 0x8000;
  if (!called) return;
  Sent *s = malloc(sizeof *s); *s = (Sent){called, called_with, client, e};
  pthread_t t; if (pthread_create(&t, NULL, arrive, s)) abort(); pthread_detach(t);
}
void IOHIDEventSystemClientScheduleWithRunLoop(P client, P loop, P mode) { (void)client; (void)loop; (void)mode; }
void IOHIDEventSystemClientUnscheduleWithRunLoop(P client, P loop, P mode) { (void)client; (void)loop; (void)mode; }
void IOHIDEventSystemClientRegisterEventCallback(P client, Call f, P target, P refcon) { (void)client; (void)target; called = f; called_with = refcon; }
void IOHIDEventSystemClientUnregisterEventCallback(P client, Call f, P target, P refcon) { (void)client; (void)f; (void)target; (void)refcon; called = NULL; }
