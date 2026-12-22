/* lua-cjson of OpenResty (third_party/lua-cjson, unchanged sources). Its strbuf.h has no include guard, so the buffer half is std_cjson_buf.c. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wmissing-field-initializers"
#include "../../third_party/lua-cjson/lua_cjson.c"
