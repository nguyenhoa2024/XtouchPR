/* noio.c: see port.h. */
#include "allheaders.h"
extern l_ok moc_no_pixWrite(const char *f, PIX *p, l_int32 k); extern PIX *moc_no_pixRead(const char *f); extern PIX *moc_no_pixReadTiff(const char *f, l_int32 n); extern l_ok moc_no_pixDisplayWrite(PIX *p, l_int32 r);
extern l_ok moc_no_pixaConvertToPdf(PIXA *a, l_int32 r, l_float32 s, l_int32 t, l_int32 q, const char *l, const char *f); extern PIX *moc_no_pixaDisplayTiledInRows(PIXA *a, l_int32 d, l_int32 w, l_float32 s, l_int32 b, l_int32 e, l_int32 o);
l_ok moc_no_pixWrite(const char *f, PIX *p, l_int32 k) { (void)f; (void)p; (void)k; return 1; }
PIX *moc_no_pixRead(const char *f) { (void)f; return NULL; }
PIX *moc_no_pixReadTiff(const char *f, l_int32 n) { (void)f; (void)n; return NULL; }
l_ok moc_no_pixDisplayWrite(PIX *p, l_int32 r) { (void)p; (void)r; return 1; }
l_ok moc_no_pixaConvertToPdf(PIXA *a, l_int32 r, l_float32 s, l_int32 t, l_int32 q, const char *l, const char *f) { (void)a; (void)r; (void)s; (void)t; (void)q; (void)l; (void)f; return 1; }
PIX *moc_no_pixaDisplayTiledInRows(PIXA *a, l_int32 d, l_int32 w, l_float32 s, l_int32 b, l_int32 e, l_int32 o) { (void)a; (void)d; (void)w; (void)s; (void)b; (void)e; (void)o; return NULL; }
