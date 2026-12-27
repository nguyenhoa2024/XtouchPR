/* A stand-in for Core Text, Core Graphics and ImageIO on the PC (Lua/compat/ffi_jspdf.c, n_text of ffi_jscanvas.c ask moc_test_cg for every function): a "PDF" is the list of the calls made, an encoded picture its first
   pixels, and every letter is a box half as wide as the font is high, on the baseline and 0.7 of the size high; U+1F600 is a picture. moc_test_cg_live counts the objects that were not released. */
#include <math.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
typedef const void *TcRef; typedef struct { double x, y; } TcPoint; typedef struct { double x, y, w, h; } TcRect; typedef struct { double a, b, c, d, x, y; } TcMatrix; typedef struct { long at, n; } TcRange;
typedef struct { unsigned v; void (*draw)(void *, void *); void (*release)(void *); } TcCalls;
typedef struct Tc { int refs, kind; char *s; size_t n; double v[20]; struct Tc *a, *b; TcCalls calls; void *info; uint8_t *px; size_t w, h; TcMatrix m; int depth; } Tc;
int moc_test_cg_live;
static Tc *tc(int kind) { Tc *o = calloc(1, sizeof *o); o->refs = 1; o->kind = kind; moc_test_cg_live++; return o; }
static void *tc_keep(const void *p) { if (p) ((Tc *)(uintptr_t)p)->refs++; return (void *)(uintptr_t)p; }
static void tc_CFRelease(TcRef p) { Tc *o = (void *)(uintptr_t)p; if (--o->refs) return; if (o->calls.release) o->calls.release(o->info); if (o->a) tc_CFRelease(o->a); if (o->b) tc_CFRelease(o->b); free(o->s); free(o); moc_test_cg_live--; }
static void tc_say(void *c, const char *f, ...) {
  Tc *o = c; char t[400]; va_list l;
  if (o->kind != 'P') return;
  va_start(l, f); int n = vsnprintf(t, sizeof t, f, l); va_end(l);
  o = o->a; o->s = realloc(o->s, o->n + (size_t)n + 2); memcpy(o->s + o->n, t, (size_t)n); o->n += (size_t)n; o->s[o->n++] = '\n';
}
static Tc tc_font_key, tc_context_key, tc_yes, tc_quality; static TcRef tc_font_key_p = &tc_font_key, tc_context_key_p = &tc_context_key, tc_yes_p = &tc_yes, tc_quality_p = &tc_quality; static int tc_calls;
static TcRef tc_CFStringCreateWithCString(TcRef a, const char *s, uint32_t e) { (void)a; (void)e; Tc *o = tc('s'); o->s = strdup(s); o->n = strlen(s); return o; }
static long tc_CFStringCompare(TcRef a, TcRef b, unsigned long f) { (void)f; return strcasecmp(((const Tc *)a)->s, ((const Tc *)b)->s); }
static TcRef tc_CFDictionaryCreate(TcRef a, const void **k, const void **v, long n, const void *x, const void *y) { (void)a; (void)k; (void)n; (void)x; (void)y; Tc *o = tc('d'); o->a = tc_keep(v[0]); return o; }
static TcRef tc_CFDictionaryGetValue(TcRef d, TcRef k) { (void)k; return ((const Tc *)d)->a; }
static TcRef tc_CFAttributedStringCreate(TcRef a, TcRef s, TcRef d) { (void)a; Tc *o = tc('t'); o->a = tc_keep(s); o->b = tc_keep(d); return o; }
static TcRef tc_CFNumberCreate(TcRef a, long t, const void *p) { (void)a; (void)t; Tc *o = tc('n'); o->v[0] = *(const double *)p; return o; }
static TcRef tc_CFArrayGetValueAtIndex(TcRef a, long i) { (void)i; return a; }
static long tc_CFArrayGetCount(TcRef a) { (void)a; return 1; }
static void *tc_CFDataCreateMutable(TcRef a, long n) { (void)a; (void)n; return tc('D'); }
static const uint8_t *tc_CFDataGetBytePtr(TcRef d) { return (const uint8_t *)((const Tc *)d)->s; }
static long tc_CFDataGetLength(TcRef d) { return (long)((const Tc *)d)->n; }
static TcRef tc_CTFontCreateWithName(TcRef n, double z, const void *m) { (void)m; Tc *o = tc('f'); const char *s = ((const Tc *)n)->s; o->s = strdup(!strcasecmp(s, "Courier") ? "Courier" : "Helvetica"); o->v[0] = z; return o; }
static TcRef tc_CTFontCreateCopyWithSymbolicTraits(TcRef f, double z, const void *m, uint32_t v, uint32_t k) { (void)m; (void)k; Tc *o = tc('f'); o->s = strdup(((const Tc *)f)->s); o->v[0] = z; o->v[1] = v; return o; }
static TcRef tc_CTFontCopyFamilyName(TcRef f) { return tc_CFStringCreateWithCString(NULL, ((const Tc *)f)->s, 0); }
static double tc_CTFontGetAscent(TcRef f) { return ((const Tc *)f)->v[0] * 0.75; }
static double tc_CTFontGetDescent(TcRef f) { return ((const Tc *)f)->v[0] * 0.25; }
static uint32_t tc_CTFontGetSymbolicTraits(TcRef f) { return (uint32_t)((const Tc *)f)->v[1]; }
static TcRef tc_CTLineCreateWithAttributedString(TcRef s) { Tc *o = tc('l'); o->a = tc_keep(s); return o; }
#define TC_TEXT(l) (((const Tc *)(l))->a->a->s)
#define TC_FONT(l) (((const Tc *)(l))->a->b->a)
static TcRef tc_CTLineGetGlyphRuns(TcRef l) { return l; }
static TcRef tc_CTRunGetAttributes(TcRef l) { return ((const Tc *)l)->a->b; }
static double tc_CTLineGetTypographicBounds(TcRef l, double *a, double *b, double *c) { (void)a; (void)b; (void)c; return (double)strlen(TC_TEXT(l)) * TC_FONT(l)->v[0] / 2; }
static long tc_CTRunGetGlyphCount(TcRef l) { return (long)strlen(TC_TEXT(l)); }
static void tc_CTRunGetGlyphs(TcRef l, TcRange r, uint16_t *g) { (void)r; for (size_t i = 0; TC_TEXT(l)[i]; i++) g[i] = (uint8_t)TC_TEXT(l)[i]; }
static void tc_CTRunGetPositions(TcRef l, TcRange r, TcPoint *p) { (void)r; for (size_t i = 0; TC_TEXT(l)[i]; i++) p[i] = (TcPoint){(double)i * TC_FONT(l)->v[0] / 2, 0}; }
static TcRef tc_CTFontCreatePathForGlyph(TcRef f, uint16_t g, const void *m) { (void)m; if (g == ' ') return NULL; Tc *o = tc('p'); o->v[0] = ((const Tc *)f)->v[0]; return o; }
static _Bool tc_CGPathIsEmpty(TcRef p) { (void)p; return 0; }
static TcRect tc_CGPathGetPathBoundingBox(TcRef p) { double z = ((const Tc *)p)->v[0]; return (TcRect){0, 0, z / 2, z * 0.7}; }
static void tc_CTFontDrawGlyphs(TcRef f, const uint16_t *g, const TcPoint *p, size_t n, void *c) { (void)f; (void)g; (void)p; (void)n; (void)c; }
static void tc_CTRunDraw(TcRef l, void *c, TcRange r) {                       /* every pixel whose middle is in a letter; 1/2 of the coverage when the letters are stroked */
  (void)r; Tc *o = c; double z = TC_FONT(l)->v[0], det = o->m.a * o->m.d - o->m.b * o->m.c; const char *s = TC_TEXT(l);
  for (size_t y = 0; y < o->h; y++) for (size_t x = 0; x < o->w; x++) {
    double u = (double)x + 0.5 - o->m.x, v = (double)(o->h - y) - 0.5 - o->m.y, X = (o->m.d * u - o->m.c * v) / det, Y = (o->m.a * v - o->m.b * u) / det;
    if (X >= 0 && Y >= 0 && Y < z * 0.7 && X < (double)strlen(s) * z / 2 && s[(size_t)(X / (z / 2))] != ' ') o->px[(y * o->w + x) * 4 + 3] = o->v[1] != 0 ? 128 : 255;
  }
}
static TcRef tc_CGColorSpaceCreateDeviceRGB(void) { return tc('c'); }
static TcRef tc_CGColorSpaceCreatePattern(TcRef b) { (void)b; return tc('c'); }
static TcRef tc_CGColorCreate(TcRef s, const double *v) { (void)s; Tc *o = tc('C'); memcpy(o->v, v, 4 * sizeof *v); return o; }
static void *tc_CGBitmapContextCreate(void *p, size_t w, size_t h, size_t b, size_t row, TcRef s, uint32_t i) { (void)b; (void)row; (void)s; (void)i; Tc *o = tc('B'); o->px = p; o->w = w; o->h = h; o->m = (TcMatrix){1, 0, 0, 1, 0, 0}; return o; }
static TcRef tc_CGBitmapContextCreateImage(void *c) { const Tc *o = c; Tc *i = tc('i'); i->n = o->w * o->h * 4; i->s = malloc(i->n + 1); memcpy(i->s, o->px, i->n); i->w = o->w; i->h = o->h; return i; }
static TcRef tc_CGDataConsumerCreateWithCFData(void *d) { Tc *o = tc('o'); o->a = tc_keep(d); return o; }
static void *tc_CGPDFContextCreate(TcRef to, const TcRect *b, TcRef i) { (void)i; Tc *o = tc('P'); o->a = tc_keep(((const Tc *)to)->a); tc_say(o, "%%PDF %g %g", b->w, b->h); return o; }
static void tc_CGPDFContextClose(void *c) { tc_say(c, "trailer\n<< /Size 7 /Root 5 0 R >>\nstartxref\n99\n%%%%EOF"); }
static void tc_CGContextBeginPage(void *c, const TcRect *b) { tc_say(c, "page %g %g", b->w, b->h); }
static void tc_CGContextEndPage(void *c) { tc_say(c, ((Tc *)c)->depth ? "END OF PAGE WITH A SAVED STATE" : "end"); }
static void tc_CGContextSaveGState(void *c) { ((Tc *)c)->depth++; tc_say(c, "q"); }
static void tc_CGContextRestoreGState(void *c) { ((Tc *)c)->depth--; tc_say(c, "Q"); }
static void tc_CGContextConcatCTM(void *c, TcMatrix n) { Tc *o = c; TcMatrix m = o->m; tc_say(c, "%g %g %g %g %g %g cm", n.a, n.b, n.c, n.d, n.x, n.y); o->m = (TcMatrix){m.a * n.a + m.c * n.b, m.b * n.a + m.d * n.b, m.a * n.c + m.c * n.d, m.b * n.c + m.d * n.d, m.a * n.x + m.c * n.y + m.x, m.b * n.x + m.d * n.y + m.y}; }
static void tc_CGContextTranslateCTM(void *c, double x, double y) { tc_CGContextConcatCTM(c, (TcMatrix){1, 0, 0, 1, x, y}); }
static void tc_CGContextScaleCTM(void *c, double x, double y) { tc_CGContextConcatCTM(c, (TcMatrix){x, 0, 0, y, 0, 0}); }
static void tc_point(Tc *o, double x, double y) { if (o->kind != 'P') return; if (!o->n || x < o->v[4]) o->v[4] = x; if (!o->n || y < o->v[5]) o->v[5] = y; if (!o->n || x > o->v[6]) o->v[6] = x; if (!o->n || y > o->v[7]) o->v[7] = y; o->n = 1; }
static void tc_CGContextBeginPath(void *c) { ((Tc *)c)->n = 0; }
static void tc_CGContextMoveToPoint(void *c, double x, double y) { tc_point(c, x, y); tc_say(c, "%g %g m", x, y); }
static void tc_CGContextAddLineToPoint(void *c, double x, double y) { tc_point(c, x, y); tc_say(c, "%g %g l", x, y); }
static void tc_CGContextAddQuadCurveToPoint(void *c, double a, double b, double x, double y) { tc_point(c, x, y); tc_say(c, "%g %g %g %g v", a, b, x, y); }
static void tc_CGContextAddCurveToPoint(void *c, double a, double b, double d, double e, double x, double y) { tc_point(c, x, y); tc_say(c, "%g %g %g %g %g %g c", a, b, d, e, x, y); }
static void tc_CGContextClosePath(void *c) { tc_say(c, "h"); }
static void tc_CGContextAddRect(void *c, TcRect r) { tc_say(c, "%g %g %g %g re", r.x, r.y, r.w, r.h); }
static TcRect tc_CGContextGetPathBoundingBox(void *c) { const Tc *o = c; return (TcRect){o->v[4], o->v[5], o->v[6] - o->v[4], o->v[7] - o->v[5]}; }          /* right without a matrix only */
static _Bool tc_CGContextIsPathEmpty(void *c) { return !((Tc *)c)->n; }
#define TC_WORD(name, word) static void tc_##name(void *c) { tc_say(c, word); }
TC_WORD(CGContextFillPath, "f") TC_WORD(CGContextEOFillPath, "f*") TC_WORD(CGContextStrokePath, "S") TC_WORD(CGContextClip, "W n") TC_WORD(CGContextEOClip, "W* n") TC_WORD(CGContextReplacePathWithStrokedPath, "outline")
#define TC_COLOR(name, word) static void tc_##name(void *c, TcRef k) { const double *v = ((const Tc *)k)->v; tc_say(c, "%g %g %g %g " word, v[0], v[1], v[2], v[3]); }
TC_COLOR(CGContextSetFillColorWithColor, "sc") TC_COLOR(CGContextSetStrokeColorWithColor, "SC")
static void tc_CGContextSetFillColorSpace(void *c, TcRef s) { (void)s; tc_say(c, "/Pattern cs"); }
static TcRef tc_CGPatternCreate(void *info, TcRect b, TcMatrix m, double x, double y, int t, _Bool k, const TcCalls *f) { (void)k; Tc *o = tc('Q'); double v[] = {b.w, b.h, x, y, t, m.a, m.b, m.c, m.d, m.x, m.y}; memcpy(o->v, v, sizeof v); o->calls = *f; o->info = info; return o; }
static void tc_CGContextSetFillPattern(void *c, TcRef p, const double *a) { const Tc *o = p; const double *v = o->v; (void)a; tc_say(c, "tile %g %g step %g %g kind %g matrix %g %g %g %g %g %g {", v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10]); o->calls.draw(o->info, c); tc_say(c, "}"); }
static void tc_CGContextSetAlpha(void *c, double a) { if (((Tc *)c)->v[10] != a - 1) tc_say(c, "%g alpha", a); ((Tc *)c)->v[10] = a - 1; }          /* changes only, to keep the lists short */
static void tc_CGContextSetBlendMode(void *c, int m) { if (((Tc *)c)->v[11] != m) tc_say(c, "%d blend", m); ((Tc *)c)->v[11] = m; }
static void tc_CGContextSetShadowWithColor(void *c, TcPoint p, double b, TcRef k) { if (k) tc_say(c, "shadow %g %g blur %g colour %g %g %g %g", p.x, p.y, b, ((const Tc *)k)->v[0], ((const Tc *)k)->v[1], ((const Tc *)k)->v[2], ((const Tc *)k)->v[3]); }
static void tc_CGContextSetLineWidth(void *c, double w) { tc_say(c, "%g w", w); }
static void tc_CGContextSetLineCap(void *c, int v) { tc_say(c, "%d J", v); }
static void tc_CGContextSetLineJoin(void *c, int v) { tc_say(c, "%d j", v); }
static void tc_CGContextSetMiterLimit(void *c, double v) { tc_say(c, "%g M", v); }
static void tc_CGContextSetLineDash(void *c, double o, const double *d, size_t n) { if (n) tc_say(c, "[ %zu: %g %g ] %g d", n, d[0], d[1], o); }
static void tc_CGContextSetShouldAntialias(void *c, _Bool v) { tc_say(c, "antialias %d", v); }
static void tc_CGContextSetInterpolationQuality(void *c, int v) { tc_say(c, "smooth %d", v); }
static void tc_CGContextDrawImage(void *c, TcRect r, TcRef i) { const Tc *o = i; tc_say(c, "image %zu %zu %02x%02x%02x%02x in %g %g %g %g", o->w, o->h, o->s[0] & 255, o->s[1] & 255, o->s[2] & 255, o->s[3] & 255, r.x, r.y, r.w, r.h); }
static void tc_CGContextSetTextDrawingMode(void *c, int m) { ((Tc *)c)->v[1] = m; tc_say(c, "%d Tr", m); }
static void tc_CGContextSetTextPosition(void *c, double x, double y) { (void)c; (void)x; (void)y; }
static void tc_CTLineDraw(TcRef l, void *c) { tc_say(c, "(%s) %s %g%s Tj", TC_TEXT(l), TC_FONT(l)->s, TC_FONT(l)->v[0], TC_FONT(l)->v[1] == 0 ? "" : TC_FONT(l)->v[1] == 2 ? " bold" : TC_FONT(l)->v[1] == 1 ? " italic" : " bold italic"); }
static TcRef tc_CGGradientCreateWithColorComponents(TcRef s, const double *v, const double *at, size_t n) { (void)s; Tc *o = tc('g'); o->v[0] = (double)n; for (int i = 0; i < 4; i++) { o->v[1 + i] = v[i]; o->v[5 + i] = v[4 * (n - 1) + (size_t)i]; } o->v[9] = at[0]; o->v[10] = at[n - 1]; return o; }
static void tc_shade(void *c, TcRef g) { const double *v = ((const Tc *)g)->v; tc_say(c, "%g colours from %g: %g %g %g %g to %g: %g %g %g %g", v[0], v[9], v[1], v[2], v[3], v[4], v[10], v[5], v[6], v[7], v[8]); }
static void tc_CGContextDrawLinearGradient(void *c, TcRef g, TcPoint a, TcPoint b, uint32_t o) { tc_shade(c, g); tc_say(c, "linear %g %g %g %g %u", a.x, a.y, b.x, b.y, o); }
static void tc_CGContextDrawRadialGradient(void *c, TcRef g, TcPoint a, double r, TcPoint b, double q, uint32_t o) { tc_shade(c, g); tc_say(c, "radial %g %g %g %g %g %g %u", a.x, a.y, r, b.x, b.y, q, o); }
static TcRef tc_CGImageDestinationCreateWithData(void *d, TcRef t, size_t n, TcRef o) { (void)n; (void)o; Tc *r = tc('e'); r->a = tc_keep(d); r->s = strdup(((const Tc *)t)->s); return r; }
static void tc_CGImageDestinationAddImage(TcRef d, TcRef i, TcRef o) {
  const Tc *e = d, *p = i; Tc *to = e->a; char t[160]; int jpeg = !strcmp(e->s, "public.jpeg");
  snprintf(t, sizeof t, "%s %zu %zu %g ", jpeg ? "\xff\xd8\xff\xe0" : "\x89PNG", p->w, p->h, o ? ((const Tc *)o)->a->v[0] : -1.0); for (size_t k = 0; k < p->n && k < 16; k++) sprintf(t + strlen(t), "%02x", p->s[k] & 255);
  to->s = strdup(t); to->n = strlen(t);
}
static _Bool tc_CGImageDestinationFinalize(TcRef d) { return ((const Tc *)d)->a->n > 0; }
void *moc_test_cg(const char *name) {
#define TC(n) if (!strcmp(name, #n)) return (void *)tc_##n;
  TC(CFStringCreateWithCString) TC(CFStringCompare) TC(CFDictionaryCreate) TC(CFDictionaryGetValue) TC(CFAttributedStringCreate) TC(CFNumberCreate) TC(CFArrayGetValueAtIndex) TC(CFArrayGetCount) TC(CFRelease) TC(CFDataCreateMutable)
  TC(CFDataGetBytePtr) TC(CFDataGetLength) TC(CTFontCreateWithName) TC(CTFontCreateCopyWithSymbolicTraits) TC(CTFontCopyFamilyName) TC(CTFontGetAscent) TC(CTFontGetDescent) TC(CTFontGetSymbolicTraits) TC(CTLineCreateWithAttributedString)
  TC(CTLineGetGlyphRuns) TC(CTRunGetAttributes) TC(CTLineGetTypographicBounds) TC(CTRunGetGlyphCount) TC(CTRunGetGlyphs) TC(CTRunGetPositions) TC(CTFontCreatePathForGlyph) TC(CGPathIsEmpty) TC(CGPathGetPathBoundingBox) TC(CTFontDrawGlyphs)
  TC(CTRunDraw) TC(CTLineDraw) TC(CGColorSpaceCreateDeviceRGB) TC(CGColorSpaceCreatePattern) TC(CGColorCreate) TC(CGBitmapContextCreate) TC(CGBitmapContextCreateImage) TC(CGDataConsumerCreateWithCFData) TC(CGPDFContextCreate)
  TC(CGPDFContextClose) TC(CGContextBeginPage) TC(CGContextEndPage) TC(CGContextSaveGState) TC(CGContextRestoreGState) TC(CGContextConcatCTM) TC(CGContextTranslateCTM) TC(CGContextScaleCTM) TC(CGContextBeginPath) TC(CGContextMoveToPoint)
  TC(CGContextAddLineToPoint) TC(CGContextAddQuadCurveToPoint) TC(CGContextAddCurveToPoint) TC(CGContextClosePath) TC(CGContextAddRect) TC(CGContextGetPathBoundingBox) TC(CGContextIsPathEmpty) TC(CGContextFillPath) TC(CGContextEOFillPath)
  TC(CGContextStrokePath) TC(CGContextClip) TC(CGContextEOClip) TC(CGContextReplacePathWithStrokedPath) TC(CGContextSetFillColorWithColor) TC(CGContextSetStrokeColorWithColor) TC(CGContextSetFillColorSpace) TC(CGPatternCreate)
  TC(CGContextSetFillPattern) TC(CGContextSetAlpha) TC(CGContextSetBlendMode) TC(CGContextSetShadowWithColor) TC(CGContextSetLineWidth) TC(CGContextSetLineCap) TC(CGContextSetLineJoin) TC(CGContextSetMiterLimit) TC(CGContextSetLineDash)
  TC(CGContextSetShouldAntialias) TC(CGContextSetInterpolationQuality) TC(CGContextDrawImage) TC(CGContextSetTextDrawingMode) TC(CGContextSetTextPosition) TC(CGGradientCreateWithColorComponents) TC(CGContextDrawLinearGradient)
  TC(CGContextDrawRadialGradient) TC(CGImageDestinationCreateWithData) TC(CGImageDestinationAddImage) TC(CGImageDestinationFinalize)
  if (!strcmp(name, "CTFontCopyPostScriptName")) return (void *)tc_CTFontCopyFamilyName;
  if (!strcmp(name, "kCTFontAttributeName")) return &tc_font_key_p;
  if (!strcmp(name, "kCTForegroundColorFromContextAttributeName")) return &tc_context_key_p;
  if (!strcmp(name, "kCFBooleanTrue")) return &tc_yes_p;
  if (!strcmp(name, "kCGImageDestinationLossyCompressionQuality")) return &tc_quality_p;
  if (!strncmp(name, "kCFType", 7)) return &tc_calls;
  if (!strcmp(name, "CFStringGetLength")) return (void *)tc_CFDataGetLength;
  fprintf(stderr, "moc_test_cg: %s is missing\n", name);
  return NULL;
}
