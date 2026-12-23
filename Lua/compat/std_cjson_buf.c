/* lua-cjson of OpenResty (third_party/lua-cjson, unchanged sources). Buffers and number formatting; see std_cjson.c. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#pragma GCC diagnostic ignored "-Wunused-parameter"
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wmissing-field-initializers"
#include "../../third_party/lua-cjson/strbuf.c"
#include "../../third_party/lua-cjson/fpconv.c"
