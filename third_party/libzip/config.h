/* XtouchPR: written by hand for iOS and Linux (tests); upstream generates it with CMake. zlib only, no encryption. */
#ifndef HAD_CONFIG_H
#define HAD_CONFIG_H
#define ENABLE_FDOPEN
#define HAVE_FILENO
#define HAVE_FCHMOD
#define HAVE_FSEEKO
#define HAVE_FTELLO
#define HAVE_LOCALTIME_R
#define HAVE_SNPRINTF
#define HAVE_STRCASECMP
#define HAVE_STRDUP
#define HAVE_STRTOLL
#define HAVE_STRTOULL
#define HAVE_STDBOOL_H
#define HAVE_STRINGS_H
#define HAVE_UNISTD_H
#ifdef __APPLE__
#define HAVE_ARC4RANDOM
#else
#define HAVE_EXPLICIT_BZERO
#endif
#define SIZEOF_OFF_T 8
#define SIZEOF_SIZE_T 8
#define PACKAGE "libzip"
#define VERSION "1.12.1"
#endif
