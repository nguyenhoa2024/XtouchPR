/* Just what iOS/CompatElements.c uses; implemented in tests/elements.c. */
#ifndef STUB_OBJC
#define STUB_OBJC
typedef struct objc_object { struct objc_class *isa; } *id; typedef struct objc_class *Class; typedef const char *SEL;
Class object_getClass(id o); const char *object_getClassName(id o); Class objc_getClass(const char *name); SEL sel_registerName(const char *name); signed char class_respondsToSelector(Class c, SEL s);
#endif
