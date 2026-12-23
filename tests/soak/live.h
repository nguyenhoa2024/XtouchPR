/* Bytes that are allocated now: exact, unlike the resident size. */
#include <stddef.h>
#if defined(__SANITIZE_ADDRESS__)
size_t __sanitizer_get_current_allocated_bytes(void);
static inline long live(void){ return (long)__sanitizer_get_current_allocated_bytes(); }
#else
#include <malloc.h>
static inline long live(void){ struct mallinfo2 m = mallinfo2(); return (long)(m.uordblks + m.hblkhd); }
#endif
