/* port.h: included before every file of the static library (GCC_PREFIX_HEADER, -include). Written for XtouchPR, not part of Tesseract.
 * A fatal error of Tesseract 3.02 ends the process (exit, abort, a wanted crash). Here it is a C++ exception that iOS/TessBridge.cpp turns into an error of the script. */
#ifndef MOC_TESS_PORT_H
#define MOC_TESS_PORT_H
#define GRAPHICS_DISABLED 1
#define NO_CUBE_BUILD 1
/* Leptonica: no file formats, no messages on stderr. */
#define NO_CONSOLE_IO 1
#define HAVE_LIBJPEG 0
#define HAVE_LIBPNG 0
#define HAVE_LIBTIFF 0
#define HAVE_LIBZ 0
#define HAVE_LIBGIF 0
#define HAVE_LIBUNGIF 0
#define HAVE_LIBWEBP 0
#define HAVE_LIBWEBP_ANIM 0
#define HAVE_LIBJP2K 0
#ifdef __cplusplus
#define VERSION "3.02.02"
struct TessFatal { char what[240]; bool sound; };
extern void tess_fatal(const char *what) __attribute__((noreturn));      /* throws TessFatal: the recognizer must not be used or freed any more */
extern void tess_refuse(const char *what) __attribute__((noreturn));     /* the same before anything was built from the file: the recognizer can be freed */
extern int (*tess_cancel)(void);                                         /* asked before every word (and inside of long ones); not 0: the recognition ends without a result */
extern bool tess_stopped(void);
extern const char *tess_spare_dir;                                       /* folder of the language files inside the application; read when the wanted folder has none of that name */
/* Pictures come as pixels and nothing is written: the file formats of Leptonica are not part of the library (these six do nothing, port/noio.c). */
#define pixWrite moc_no_pixWrite
#define pixRead moc_no_pixRead
#define pixReadTiff moc_no_pixReadTiff
#define pixDisplayWrite moc_no_pixDisplayWrite
#define pixaConvertToPdf moc_no_pixaConvertToPdf
#define pixaDisplayTiledInRows moc_no_pixaDisplayTiledInRows
#endif
#endif
