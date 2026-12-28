/* ffi_jscore.h: the functions of JavaScriptCore that ffi_jscore.c loads, shared with ffi_jsnode.c (the native half of the Node-like runtime of a context). */
#ifndef MOC_FFI_JSCORE_H
#define MOC_FFI_JSCORE_H
#include <stddef.h>
#include <stdint.h>

typedef struct OpaqueContext *Ctx;
typedef const struct OpaqueValue *Val;
typedef struct OpaqueValue *Obj;
typedef struct OpaqueString *Str;
typedef Val (*CallFn)(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception);
typedef struct { int version; unsigned attributes; const char *name; void *parent; const void *values, *functions; void (*initialize)(Ctx, Obj); void (*finalize)(Obj); void *has, *get, *set, *del, *names; CallFn call; void *construct, *instance, *convert; } ClassDef;      /* JSClassDefinition */
#define MOC_JSC_FUNCTIONS(X) \
  X(Ctx, JSGlobalContextCreateInGroup, (void *group, void *cls)) X(Ctx, JSGlobalContextRetain, (Ctx)) X(void, JSGlobalContextRelease, (Ctx)) X(void *, JSContextGetGroup, (Ctx)) X(Obj, JSContextGetGlobalObject, (Ctx)) \
  X(Str, JSStringCreateWithUTF8CString, (const char *)) X(Str, JSStringCreateWithCharacters, (const uint16_t *, size_t)) X(void, JSStringRelease, (Str)) X(size_t, JSStringGetMaximumUTF8CStringSize, (Str)) X(size_t, JSStringGetUTF8CString, (Str, char *, size_t)) \
  X(Val, JSEvaluateScript, (Ctx, Str, Obj, Str, int, Val *)) X(int, JSValueGetType, (Ctx, Val)) X(Val, JSValueMakeNumber, (Ctx, double)) X(Val, JSValueMakeBoolean, (Ctx, _Bool)) X(Val, JSValueMakeString, (Ctx, Str)) \
  X(Val, JSValueMakeNull, (Ctx)) X(Val, JSValueMakeUndefined, (Ctx)) X(double, JSValueToNumber, (Ctx, Val, Val *)) X(_Bool, JSValueToBoolean, (Ctx, Val)) X(Str, JSValueToStringCopy, (Ctx, Val, Val *)) \
  X(void, JSValueProtect, (Ctx, Val)) X(void, JSValueUnprotect, (Ctx, Val)) X(_Bool, JSValueIsArray, (Ctx, Val)) X(_Bool, JSValueIsStrictEqual, (Ctx, Val, Val)) \
  X(Val, JSObjectGetProperty, (Ctx, Obj, Str, Val *)) X(void, JSObjectSetProperty, (Ctx, Obj, Str, Val, unsigned, Val *)) X(Val, JSObjectGetPropertyAtIndex, (Ctx, Obj, unsigned, Val *)) X(void, JSObjectSetPropertyAtIndex, (Ctx, Obj, unsigned, Val, Val *)) \
  X(Val, JSObjectCallAsFunction, (Ctx, Obj, Obj, size_t, const Val *, Val *)) X(_Bool, JSObjectIsFunction, (Ctx, Obj)) X(Obj, JSObjectMakeArray, (Ctx, size_t, const Val *, Val *)) X(Obj, JSObjectMake, (Ctx, void *, void *)) \
  X(_Bool, JSValueIsDate, (Ctx, Val)) X(Str, JSValueCreateJSONString, (Ctx, Val, unsigned, Val *)) X(Val, JSValueMakeFromJSONString, (Ctx, Str)) X(Obj, JSValueToObject, (Ctx, Val, Val *)) \
  X(Obj, JSObjectCallAsConstructor, (Ctx, Obj, size_t, const Val *, Val *)) X(_Bool, JSObjectIsConstructor, (Ctx, Obj)) X(_Bool, JSCheckScriptSyntax, (Ctx, Str, Str, int, Val *)) \
  X(void *, JSClassCreate, (const ClassDef *)) X(void *, JSObjectGetPrivate, (Obj)) X(void *, JSObjectCopyPropertyNames, (Ctx, Obj)) X(size_t, JSPropertyNameArrayGetCount, (void *)) X(Str, JSPropertyNameArrayGetNameAtIndex, (void *, size_t)) X(void, JSPropertyNameArrayRelease, (void *)) \
  X(Obj, JSObjectMakeFunctionWithCallback, (Ctx, Str, CallFn))
#define MOC_JSC_EXTERN(ret, name, args) extern ret (*name) args;
MOC_JSC_FUNCTIONS(MOC_JSC_EXTERN)
/* Typed arrays (iOS 10 and later): NULL where the library has none; the file functions that carry bytes then answer ENOSYS. */
extern void *(*JSObjectGetTypedArrayBytesPtr)(Ctx, Obj, Val *);
extern size_t (*JSObjectGetTypedArrayByteLength)(Ctx, Obj, Val *);
extern size_t (*JSObjectGetTypedArrayByteOffset)(Ctx, Obj, Val *);         /* the bytes pointer is the start of the buffer: a view begins this far in */

/* ffi_jsnode.c */
Obj moc_jsnode_host(Ctx ctx);                                            /* the object of native functions given to the runtime's JavaScript */
void moc_jsmore_host(Ctx ctx, Obj host);                                 /* ffi_jsmore.c: adds host.more */
void moc_jscanvas_host(Ctx ctx, Obj host);                               /* ffi_jscanvas.c: adds host.canvas */
void moc_jsffi_host(Ctx ctx, Obj host);                                 /* ffi_jsffi.c: adds host.ffi */
void moc_jsffi_release(Ctx ctx);                                         /* its callbacks answer 0 from now on */
void moc_jspdf_host(Ctx ctx, Obj canvas);                                /* ffi_jspdf.c: adds letters, PNG, JPEG and PDF of the system to host.canvas */
const char *moc_jsnode_source(const char *name, size_t *size);           /* jsnode_embed.c: the JavaScript of the runtime, by file name */
int moc_js_fd(Ctx ctx, int fd, int keep);                                 /* the context has this file or pipe open (keep), or no more */
void moc_jsnode_release(Ctx ctx);                                        /* closes those it still has */
/* ffi_jsnet.c: sockets of the runtime */
void moc_jsnet_host(Ctx ctx, Obj host);                                 /* adds host.net */
void moc_jsnet_release(Ctx ctx);                                         /* closes what the context still holds */
int moc_jsnet_ready(void);                                               /* a watched socket became ready since the last call */
int moc_jsnet_watched(void);                                             /* how many sockets are watched */
#endif
