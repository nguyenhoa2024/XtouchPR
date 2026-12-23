/* The only Objective-C syntax of this part: catch an exception thrown by foreign code (ffi_lock.c, moc_unlocked) and throw one. */
#import <objc/objc.h>
int moc_objc_try(void (*fn)(void *), void *arg, void **exception);
void moc_objc_throw(void *exception);
#if !__has_feature(objc_arc)
extern id objc_retain(id object);
#endif

/* 1 = an exception was thrown; *exception is retained, or NULL when it is not an Objective-C object. */
int moc_objc_try(void (*fn)(void *), void *arg, void **exception) {
  @try { fn(arg); return 0; }
  @catch (id e) {
#if __has_feature(objc_arc)
    *exception = (__bridge_retained void *)e;
#else
    *exception = (void *)objc_retain(e);
#endif
  }
  @catch (...) { *exception = 0; }
  return 1;
}
void moc_objc_throw(void *exception) {
#if __has_feature(objc_arc)
  @throw (__bridge id)exception;
#else
  @throw (id)exception;
#endif
}
