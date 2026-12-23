/* assert.h of the static library: a broken language file fails with an exception (port.h) in place of ending the application. */
#undef assert
#ifdef __cplusplus
#define MOC_ASSERT_TEXT2(x) #x
#define MOC_ASSERT_TEXT(x) MOC_ASSERT_TEXT2(x)
#define assert(x) ((x) ? (void)0 : tess_fatal("assert " __FILE__ ":" MOC_ASSERT_TEXT(__LINE__)))
#else
#define assert(x) ((void)0)
#endif
