/* A small Objective-C runtime for tests/ffi/objc.lua (Linux, x86-64): enough classes and functions to exercise Lua/compat/ffi_objc.lua. Strings, lists and dictionaries are Core Foundation objects of the
   Swift toolchain; real behaviour is checked on a device by tests/device/ffi_check.lua. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef void *P; typedef const char *S;
typedef struct Method { S sel; P imp; S types; } Method;
typedef struct Ivar { S name, types; long offset; } Ivar;
typedef struct Property { S name, attributes; } Property;
typedef struct Class { struct Class *isa, *super; S name; Method *m[64]; int n, meta, live; Ivar *iv[4]; Property *pr[4]; } Class;
static Class *all[64]; static int count;
static S sels[512]; static int nsel;
S sel_registerName(S s) { for (int i = 0; i < nsel; i++) if (!strcmp(sels[i], s)) return sels[i]; return sels[nsel++] = strdup(s); }
S sel_getName(S s) { return s; }
Class *objc_getClass(S n) { for (int i = 0; i < count; i++) if (all[i]->live && !strcmp(all[i]->name, n)) return all[i]; return NULL; }
Class *objc_allocateClassPair(Class *super, S name, size_t extra) {
    (void)extra; if (objc_getClass(name)) return NULL;
    Class *c = calloc(1, sizeof *c), *m = calloc(1, sizeof *m); c->isa = m; c->super = super; c->name = m->name = strdup(name); m->meta = 1; m->super = super ? super->isa : c; m->isa = super ? super->isa->isa : m; all[count++] = c; return c;
}
void objc_registerClassPair(Class *c) { c->live = 1; }
Class **objc_copyClassList(unsigned *n) { Class **r = malloc(sizeof all); unsigned k = 0; for (int i = 0; i < count; i++) if (all[i]->live) r[k++] = all[i]; *n = k; return r; }
extern unsigned long CFGetTypeID(P), CFStringGetTypeID(void), CFArrayGetTypeID(void), CFDictionaryGetTypeID(void);
static int known(P isa) { for (int i = 0; i < count; i++) if (all[i] == isa || all[i]->isa == isa) return 1; return 0; }
extern unsigned long __real_CFGetTypeID(P);
unsigned long __wrap_CFGetTypeID(P o) { return known(*(P *)o) ? 1 : __real_CFGetTypeID(o); }      /* our objects are not Core Foundation objects; on iOS every object answers */
Class *object_getClass(P o) {
    if (!o) return NULL; Class *c = *(Class **)o; if (known(c)) return c;
    unsigned long t = CFGetTypeID(o); return objc_getClass(t == CFStringGetTypeID() ? "NSString" : t == CFArrayGetTypeID() ? "NSArray" : t == CFDictionaryGetTypeID() ? "NSDictionary" : "NSNumber");
}
S object_getClassName(P o) { return object_getClass(o)->name; }
S class_getName(Class *c) { return c ? c->name : "nil"; } Class *class_getSuperclass(Class *c) { return c ? c->super : NULL; } signed char class_isMetaClass(Class *c) { return (signed char)c->meta; }
Method *class_getInstanceMethod(Class *c, S s) { for (; c; c = c->super) for (int i = 0; i < c->n; i++) if (c->m[i]->sel == s) return c->m[i]; return NULL; }
signed char class_respondsToSelector(Class *c, S s) { return class_getInstanceMethod(c, s) != NULL; }
signed char class_addMethod(Class *c, S s, P imp, S types) { for (int i = 0; i < c->n; i++) if (c->m[i]->sel == s) return 0; Method *m = malloc(sizeof *m); *m = (Method){s, imp, strdup(types)}; c->m[c->n++] = m; return 1; }
P class_replaceMethod(Class *c, S s, P imp, S types) { for (int i = 0; i < c->n; i++) if (c->m[i]->sel == s) { P old = c->m[i]->imp; c->m[i]->imp = imp; return old; } class_addMethod(c, s, imp, types); return NULL; }
#define COPY(name, T, field) T **name(Class *c, unsigned *n) { unsigned k = 0; while (k < 4 && c->field[k]) k++; *n = k; if (!k) return NULL; T **r = malloc(sizeof *r * (k + 1)); memcpy(r, c->field, sizeof *r * k); r[k] = NULL; return r; }
COPY(class_copyIvarList, Ivar, iv) COPY(class_copyPropertyList, Property, pr)
Method **class_copyMethodList(Class *c, unsigned *n) { *n = (unsigned)c->n; Method **r = malloc(sizeof *r * (size_t)(c->n + 1)); memcpy(r, c->m, sizeof *r * (size_t)c->n); return r; }
Ivar *class_getInstanceVariable(Class *c, S n) { for (; c; c = c->super) for (int i = 0; i < 4 && c->iv[i]; i++) if (!strcmp(c->iv[i]->name, n)) return c->iv[i]; return NULL; }
Property *class_getProperty(Class *c, S n) { for (; c; c = c->super) for (int i = 0; i < 4 && c->pr[i]; i++) if (!strcmp(c->pr[i]->name, n)) return c->pr[i]; return NULL; }
S method_getName(Method *m) { return m->sel; } S method_getTypeEncoding(Method *m) { return m->types; } P method_getImplementation(Method *m) { return m->imp; }
S ivar_getName(Ivar *v) { return v->name; } S ivar_getTypeEncoding(Ivar *v) { return v->types; } long ivar_getOffset(Ivar *v) { return v->offset; } S property_getName(Property *p) { return p->name; } S property_getAttributes(Property *p) { return p->attributes; }
P mock_lookup(P self, S sel) { Method *m = class_getInstanceMethod(object_getClass(self), sel); if (!m) { fprintf(stderr, "mock: no method %s\n", sel); abort(); } return m->imp; }
__asm__(".globl objc_msgSend\nobjc_msgSend:\n push %rbp\n mov %rsp,%rbp\n push %rdi\n push %rsi\n push %rdx\n push %rcx\n push %r8\n push %r9\n sub $64,%rsp\n movsd %xmm0,(%rsp)\n movsd %xmm1,8(%rsp)\n movsd %xmm2,16(%rsp)\n movsd %xmm3,24(%rsp)\n"
        " call mock_lookup@PLT\n mov %rax,%r11\n movsd (%rsp),%xmm0\n movsd 8(%rsp),%xmm1\n movsd 16(%rsp),%xmm2\n movsd 24(%rsp),%xmm3\n add $64,%rsp\n pop %r9\n pop %r8\n pop %rcx\n pop %rdx\n pop %rsi\n pop %rdi\n pop %rbp\n jmp *%r11\n");
/* classes */
typedef struct { Class *isa; long v; } Obj; typedef struct { double x, y; } Point; typedef struct { Point o, s; } Rect;
extern P CFStringCreateWithBytes(P, const void *, long, unsigned, unsigned char); extern long CFStringGetLength(P), CFArrayGetCount(P), CFDictionaryGetCount(P); extern P CFArrayGetValueAtIndex(P, long), CFDictionaryGetValue(P, P); extern void CFDictionaryGetKeysAndValues(P, P *, P *);
static P alloc_(P c, S s) { (void)s; Obj *o = calloc(1, sizeof *o); o->isa = c; return o; } static P init_(P o, S s) { (void)s; return o; }
static P str_(P c, S s, S t) { (void)c; (void)s; return CFStringCreateWithBytes(NULL, t, (long)strlen(t), 0x08000100, 0); } static unsigned long len_(P o, S s) { (void)s; return (unsigned long)CFStringGetLength(o); }
static unsigned long acount(P o, S s) { (void)s; return (unsigned long)CFArrayGetCount(o); } static P aat(P o, S s, unsigned long i) { (void)s; return i < (unsigned long)CFArrayGetCount(o) ? CFArrayGetValueAtIndex(o, (long)i) : NULL; }
static P dget(P o, S s, P k) { (void)s; return CFDictionaryGetValue(o, k); } static P keys[64]; static int nk; static P denum(P o, S s) { (void)s; nk = (int)CFDictionaryGetCount(o); CFDictionaryGetKeysAndValues(o, keys, NULL); return alloc_(objc_getClass("MockEnumerator"), NULL); } static P dnext(P o, S s) { (void)o; (void)s; return nk > 0 ? keys[--nk] : NULL; }
static long value_(Obj *o, S s) { (void)s; return o->v; } static void set_(Obj *o, S s, long v) { (void)s; o->v = v; } static double area(P o, S s, Rect r) { (void)o; (void)s; return r.s.x * r.s.y; } static Point mid(P o, S s, Rect r, _Bool half) { (void)o; (void)s; return (Point){half ? r.s.x / 2 : r.s.x, r.s.y}; }
static P none(P o, S s) { (void)o; (void)s; return NULL; } static int both(P o, S s, int a, P text, S sel) { (void)o; (void)s; return a + (int)CFStringGetLength(text) + (int)strlen(sel); } static P same(P o, S s, P x) { (void)o; (void)s; return x; }
typedef struct { P isa; int flags, reserved; long (*invoke)(P, P, long); } Block; static long each(P o, S s, Block *b) { (void)s; return b->invoke(b, o, 20); } static signed char yes(P o, S s, _Bool b) { (void)o; (void)s; return b; }
static void add(Class *c, S s, P imp, S t) { class_addMethod(c, sel_registerName(s), imp, t); }
__attribute__((constructor)) static void setup(void) {
    Class *o = objc_allocateClassPair(NULL, "NSObject", 0); objc_registerClassPair(o); add(o->isa, "alloc", alloc_, "@16@0:8"); add(o, "init", init_, "@16@0:8");
    Class *c = objc_allocateClassPair(o, "NSString", 0); objc_registerClassPair(c); add(c->isa, "stringWithUTF8String:", str_, "@24@0:8r*16"); add(c, "length", len_, "Q16@0:8");
    c = objc_allocateClassPair(o, "NSArray", 0); objc_registerClassPair(c); add(c, "count", acount, "Q16@0:8"); add(c, "objectAtIndex:", aat, "@24@0:8Q16"); c = objc_allocateClassPair(o, "NSNumber", 0); objc_registerClassPair(c);
    c = objc_allocateClassPair(o, "NSDictionary", 0); objc_registerClassPair(c); add(c, "objectForKey:", dget, "@24@0:8@16"); add(c, "keyEnumerator", denum, "@16@0:8"); c = objc_allocateClassPair(o, "MockEnumerator", 0); objc_registerClassPair(c); add(c, "nextObject", dnext, "@16@0:8");
    c = objc_allocateClassPair(o, "MockView", 0); objc_registerClassPair(c); add(c, "value", value_, "q16@0:8"); add(c, "setValue:", set_, "v24@0:8q16"); add(c, "area:", area, "d48@0:8{CGRect={CGPoint=dd}{CGSize=dd}}16"); add(c, "middle:half:", mid, "{CGPoint=dd}52@0:8{CGRect={CGPoint=dd}{CGSize=dd}}16B48");
    add(c, "none", none, "@16@0:8"); add(c, "add:text:selector:", both, "i36@0:8i16@20:28"); add(c, "same:", same, "@24@0:8@16"); add(c, "each:", each, "q24@0:8@?16"); add(c, "yes:", yes, "B20@0:8B16"); add(c, "_hidden:", set_, "v24@0:8q16");
    static Ivar iv = {"_value", "q", 8}; static Property pr = {"value", "Tq,V_value"}; c->iv[0] = &iv; c->pr[0] = &pr;
}
void objc_retain(P o) { (void)o; } void objc_release(P o) { (void)o; }
