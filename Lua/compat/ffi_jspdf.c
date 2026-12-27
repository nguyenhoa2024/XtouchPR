/* ffi_jspdf.c: the parts of a `canvas` in a jscore context that Core Graphics and Core Text do themselves (docs/ORIGINAL-20261225.md, "Canvas trong context"); the rest: ffi_jscanvas.c, jsnode/jscanvas.js. XtouchPR's own code.
     mask(q, text, font, size, bold, italic, x, y, left, top, w, h, bytes) -> true | undefined   coverage of a line of text in the rectangle of w * h pixels at (left, top) of the canvas, one byte a pixel. Glyphs that are
       pictures (emoji) are left out: ffi_jscanvas.c draws them
     encode(bytes, w, h, "png" | "jpeg", quality) -> Uint8Array | undefined   bytes: RGBA multiplied by alpha
     pdf(list) -> Uint8Array | undefined   the document that the recorded calls of a PDF canvas make, see one()
   q: the settings of a drawing, the P_ indexes of ffi_jscanvas.c. Everything is asked by name, as in ffi_jscanvas.c; undefined: the system has none of it (a PC). */
#include "compat.h"
#include "ffi_jscore.h"
#include <dlfcn.h>
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define UNUSED (void)function; (void)self; (void)exception; (void)count; (void)args
enum { P_STROKE, P_EVENODD, P_ALPHA, P_OP, P_HARD, P_WIDTH, P_CAP, P_JOIN, P_MITER, P_A, P_B, P_C, P_D, P_E, P_F, P_SR, P_SG, P_SB, P_SA, P_SBLUR, P_SX, P_SY, P_DASHOFF, P_NDASH, P_DASH };
typedef const void *Ref;
typedef void *Cg;
typedef struct { double x, y; } CgPoint;
typedef struct { double x, y, w, h; } CgRect;
typedef struct { double a, b, c, d, x, y; } CgMatrix;
typedef struct { long at, n; } CfRange;
typedef struct { unsigned version; void (*draw)(void *, Cg); void (*release)(void *); } CgPatternCalls;
#define CG_FUNCTIONS(X) \
  X(Ref, CFStringCreateWithCString, (Ref, const char *, uint32_t)) X(long, CFStringCompare, (Ref, Ref, unsigned long)) X(Ref, CFDictionaryCreate, (Ref, const void **, const void **, long, const void *, const void *)) X(Ref, CFDictionaryGetValue, (Ref, Ref)) \
  X(Ref, CFAttributedStringCreate, (Ref, Ref, Ref)) X(Ref, CFNumberCreate, (Ref, long, const void *)) X(Ref, CFArrayGetValueAtIndex, (Ref, long)) X(long, CFArrayGetCount, (Ref)) X(void, CFRelease, (Ref)) \
  X(void *, CFDataCreateMutable, (Ref, long)) X(const uint8_t *, CFDataGetBytePtr, (Ref)) X(long, CFDataGetLength, (Ref)) \
  X(Ref, CTFontCreateWithName, (Ref, double, const void *)) X(Ref, CTFontCreateCopyWithSymbolicTraits, (Ref, double, const void *, uint32_t, uint32_t)) X(Ref, CTFontCopyFamilyName, (Ref)) X(Ref, CTFontCopyPostScriptName, (Ref)) \
  X(uint32_t, CTFontGetSymbolicTraits, (Ref)) X(Ref, CTLineCreateWithAttributedString, (Ref)) X(void, CTLineDraw, (Ref, Cg)) X(Ref, CTLineGetGlyphRuns, (Ref)) X(Ref, CTRunGetAttributes, (Ref)) X(void, CTRunDraw, (Ref, Cg, CfRange)) \
  X(Ref, CGColorSpaceCreateDeviceRGB, (void)) X(Ref, CGColorSpaceCreatePattern, (Ref)) X(Ref, CGColorCreate, (Ref, const double *)) X(Cg, CGBitmapContextCreate, (void *, size_t, size_t, size_t, size_t, Ref, uint32_t)) X(Ref, CGBitmapContextCreateImage, (Cg)) \
  X(Ref, CGDataConsumerCreateWithCFData, (void *)) X(Cg, CGPDFContextCreate, (Ref, const CgRect *, Ref)) X(void, CGPDFContextClose, (Cg)) X(void, CGContextBeginPage, (Cg, const CgRect *)) X(void, CGContextEndPage, (Cg)) \
  X(void, CGContextSaveGState, (Cg)) X(void, CGContextRestoreGState, (Cg)) X(void, CGContextConcatCTM, (Cg, CgMatrix)) X(void, CGContextTranslateCTM, (Cg, double, double)) X(void, CGContextScaleCTM, (Cg, double, double)) \
  X(void, CGContextBeginPath, (Cg)) X(void, CGContextMoveToPoint, (Cg, double, double)) X(void, CGContextAddLineToPoint, (Cg, double, double)) X(void, CGContextAddQuadCurveToPoint, (Cg, double, double, double, double)) \
  X(void, CGContextAddCurveToPoint, (Cg, double, double, double, double, double, double)) X(void, CGContextClosePath, (Cg)) X(void, CGContextAddRect, (Cg, CgRect)) X(CgRect, CGContextGetPathBoundingBox, (Cg)) X(_Bool, CGContextIsPathEmpty, (Cg)) \
  X(void, CGContextFillPath, (Cg)) X(void, CGContextEOFillPath, (Cg)) X(void, CGContextStrokePath, (Cg)) X(void, CGContextClip, (Cg)) X(void, CGContextEOClip, (Cg)) X(void, CGContextReplacePathWithStrokedPath, (Cg)) \
  X(void, CGContextSetFillColorWithColor, (Cg, Ref)) X(void, CGContextSetStrokeColorWithColor, (Cg, Ref)) X(void, CGContextSetFillColorSpace, (Cg, Ref)) X(void, CGContextSetFillPattern, (Cg, Ref, const double *)) \
  X(Ref, CGPatternCreate, (void *, CgRect, CgMatrix, double, double, int, _Bool, const CgPatternCalls *)) X(void, CGContextSetAlpha, (Cg, double)) X(void, CGContextSetBlendMode, (Cg, int)) X(void, CGContextSetShadowWithColor, (Cg, CgPoint, double, Ref)) \
  X(void, CGContextSetLineWidth, (Cg, double)) X(void, CGContextSetLineCap, (Cg, int)) X(void, CGContextSetLineJoin, (Cg, int)) X(void, CGContextSetMiterLimit, (Cg, double)) X(void, CGContextSetLineDash, (Cg, double, const double *, size_t)) \
  X(void, CGContextSetShouldAntialias, (Cg, _Bool)) X(void, CGContextSetInterpolationQuality, (Cg, int)) X(void, CGContextDrawImage, (Cg, CgRect, Ref)) X(void, CGContextSetTextDrawingMode, (Cg, int)) X(void, CGContextSetTextPosition, (Cg, double, double)) \
  X(Ref, CGGradientCreateWithColorComponents, (Ref, const double *, const double *, size_t)) X(void, CGContextDrawLinearGradient, (Cg, Ref, CgPoint, CgPoint, uint32_t)) X(void, CGContextDrawRadialGradient, (Cg, Ref, CgPoint, double, CgPoint, double, uint32_t))
#define IO_FUNCTIONS(X) \
  X(Ref, CGImageDestinationCreateWithData, (void *, Ref, size_t, Ref)) X(void, CGImageDestinationAddImage, (Ref, Ref, Ref)) X(_Bool, CGImageDestinationFinalize, (Ref))
#define CG_VARIABLE(ret, name, params) static ret (*name) params;
CG_FUNCTIONS(CG_VARIABLE)
IO_FUNCTIONS(CG_VARIABLE)
static Ref *font_key, *context_key, *yes, *quality_key;
static const void *dict_keys, *dict_values;
static int drawing, encoding;                                                /* what was found */
static pthread_once_t once = PTHREAD_ONCE_INIT;
#ifdef __APPLE__
#define FIND(lib, name) dlsym(lib, name)
#else
extern void *moc_test_cg(const char *name) __attribute__((weak));            /* tests/jspdf_cg.h: writes down what is asked of it */
#define FIND(lib, name) (moc_test_cg ? moc_test_cg(name) : NULL)
#endif
static void find(void) {
  void *lib = dlopen("/System/Library/Frameworks/CoreText.framework/CoreText", RTLD_LAZY), *io = dlopen("/System/Library/Frameworks/ImageIO.framework/ImageIO", RTLD_LAZY);          /* Core Foundation and Core Graphics are found through Core Text */
#ifdef __APPLE__
  if (!lib) return;
#endif
  drawing = encoding = 1;
#define CG_LOAD(ret, name, params) if (!(*(void **)&name = FIND(lib, #name))) drawing = 0;
#define IO_LOAD(ret, name, params) if (!(*(void **)&name = FIND(io, #name))) encoding = 0;
  CG_FUNCTIONS(CG_LOAD)
  if (!(font_key = FIND(lib, "kCTFontAttributeName")) || !(context_key = FIND(lib, "kCTForegroundColorFromContextAttributeName")) || !(yes = FIND(lib, "kCFBooleanTrue")) || !(dict_keys = FIND(lib, "kCFTypeDictionaryKeyCallBacks")) ||
      !(dict_values = FIND(lib, "kCFTypeDictionaryValueCallBacks"))) drawing = 0;
#ifdef __APPLE__
  if (!io) encoding = 0; else
#endif
  { IO_FUNCTIONS(IO_LOAD) if (!(quality_key = FIND(io, "kCGImageDestinationLossyCompressionQuality"))) encoding = 0; }
  if (!drawing) encoding = 0;
  (void)lib; (void)io;
}
static int ready(void) { pthread_once(&once, find); return drawing; }
static void drop(Ref r) { if (r) CFRelease(r); }

static Val undefined(Ctx ctx) { return JSValueMakeUndefined(ctx); }
static double number(Ctx ctx, Val v) { return v ? JSValueToNumber(ctx, v, NULL) : 0; }
static double *view(Ctx ctx, Val v, size_t *size) {                          /* the bytes of a typed array; *size in bytes */
  Val error = NULL;
  *size = 0;
  if (!v || JSValueGetType(ctx, v) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength || !JSObjectGetTypedArrayByteOffset) return NULL;
  Obj o = (Obj)(uintptr_t)v;
  size_t n = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  char *p = error ? NULL : JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (!p || error) return NULL;
  *size = n;
  return (double *)(void *)(p + JSObjectGetTypedArrayByteOffset(ctx, o, &error));
}
static const double *settings(Ctx ctx, Val v) { size_t n; const double *q = view(ctx, v, &n); n /= 8; return q && n >= P_DASH && q[P_NDASH] >= 0 && P_DASH + q[P_NDASH] <= (double)n ? q : NULL; }
static char *utf8(Ctx ctx, Val v) {
  Str s = v ? JSValueToStringCopy(ctx, v, NULL) : NULL;
  size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
  char *p = n ? malloc(n) : NULL;
  if (p) { p[0] = 0; JSStringGetUTF8CString(s, p, n); }
  if (s) JSStringRelease(s);
  return p;
}
static Ref string(const char *s) { return s ? CFStringCreateWithCString(NULL, s, 0x08000100) : NULL; }
static Val bytes(Ctx ctx, Ref data) {                                        /* a new Uint8Array */
  long n = data ? CFDataGetLength(data) : 0;
  if (n <= 0) return undefined(ctx);
  Str s = JSStringCreateWithUTF8CString("Uint8Array");
  Val type = JSObjectGetProperty(ctx, JSContextGetGlobalObject(ctx), s, NULL), size = JSValueMakeNumber(ctx, (double)n), error = NULL;
  JSStringRelease(s);
  Obj o = type && JSValueGetType(ctx, type) == 5 ? JSObjectCallAsConstructor(ctx, (Obj)(uintptr_t)type, 1, &size, &error) : NULL;
  size_t room;
  void *to = o ? view(ctx, o, &room) : NULL;
  if (!to || room != (size_t)n) return undefined(ctx);
  memcpy(to, CFDataGetBytePtr(data), (size_t)n);
  return o;
}

/* ---------- text ---------- */
static Ref font_of(const char *wanted, double size, int bold, int italic) {   /* as in ffi_jscanvas.c: an unknown name is Helvetica */
  Ref font = NULL, name = string(wanted), one = name && size > 0 ? CTFontCreateWithName(name, size, NULL) : NULL, family = one ? CTFontCopyFamilyName(one) : NULL, ps = one ? CTFontCopyPostScriptName(one) : NULL;
  if ((family && CFStringCompare(family, name, 1) == 0) || (ps && CFStringCompare(ps, name, 1) == 0)) font = one; else drop(one);
  drop(family); drop(ps); drop(name);
  if (!font && size > 0 && (name = string("Helvetica"))) { font = CTFontCreateWithName(name, size, NULL); drop(name); }
  uint32_t traits = (bold ? 2u : 0) | (italic ? 1u : 0);
  Ref styled = font && traits ? CTFontCreateCopyWithSymbolicTraits(font, size, NULL, traits, traits) : NULL;
  if (styled) { drop(font); font = styled; }
  return font;
}
static Ref line_of(Ctx ctx, const Val *v) {                                  /* v: text, font, size, bold, italic. The colour is that of the context */
  char *text = utf8(ctx, v[0]), *name = utf8(ctx, v[1]);
  Ref font = font_of(name, number(ctx, v[2]), number(ctx, v[3]) != 0, number(ctx, v[4]) != 0), s = string(text), line = NULL;
  if (font && s) {
    const void *keys[2] = {*font_key, *context_key}, *values[2] = {font, *yes};
    Ref attributes = CFDictionaryCreate(NULL, keys, values, 2, dict_keys, dict_values), whole = attributes ? CFAttributedStringCreate(NULL, s, attributes) : NULL;
    line = whole ? CTLineCreateWithAttributedString(whole) : NULL;
    drop(whole); drop(attributes);
  }
  drop(font); drop(s); free(text); free(name);
  return line;
}
static CgMatrix matrix(const double *m) { return (CgMatrix){m[0], m[1], m[2], m[3], m[4], m[5]}; }
static void pen(Cg c, const double *q) {
  CGContextSetLineWidth(c, q[P_WIDTH]); CGContextSetLineCap(c, (int)q[P_CAP]); CGContextSetLineJoin(c, (int)q[P_JOIN]); CGContextSetMiterLimit(c, q[P_MITER]);
  CGContextSetLineDash(c, q[P_NDASH] > 0 ? q[P_DASHOFF] : 0, q[P_NDASH] > 0 ? q + P_DASH : NULL, (size_t)q[P_NDASH]);
}
static void begin_text(Cg c, double x, double y) { CGContextTranslateCTM(c, x, y); CGContextScaleCTM(c, 1, -1); CGContextSetTextPosition(c, 0, 0); }          /* the canvas counts from the top, letters from the bottom */
NATIVE(n_mask) {
  UNUSED;
  size_t room;
  const double *q = count >= 13 && ready() ? settings(ctx, args[0]) : NULL;
  double box[4];
  for (int i = 0; q && i < 4; i++) box[i] = number(ctx, args[8 + i]);
  unsigned char *to = q ? (unsigned char *)view(ctx, args[12], &room) : NULL;
  if (!to || !(box[2] >= 1 && box[3] >= 1 && box[2] <= 32768 && box[3] <= 32768) || !(fabs(box[0]) < 1e6 && fabs(box[1]) < 1e6) || (double)room < box[2] * box[3]) return undefined(ctx);
  size_t w = (size_t)box[2], h = (size_t)box[3];
  unsigned char *pixels = calloc(w * h, 4);
  Ref space = CGColorSpaceCreateDeviceRGB(), line = line_of(ctx, args + 1);
  Cg c = pixels && space && line ? CGBitmapContextCreate(pixels, w, h, 8, w * 4, space, 1) : NULL;          /* 1: kCGImageAlphaPremultipliedLast */
  if (c) {
    CGContextTranslateCTM(c, -box[0], (double)h + box[1]); CGContextScaleCTM(c, 1, -1);          /* whole pixels only, so letters stand where they would on the whole canvas */
    CGContextConcatCTM(c, matrix(q + P_A));
    if (q[P_HARD] != 0) CGContextSetShouldAntialias(c, 0);
    if (q[P_STROKE] != 0) { pen(c, q); CGContextSetTextDrawingMode(c, 1); }
    begin_text(c, number(ctx, args[6]), number(ctx, args[7]));
    Ref runs = CTLineGetGlyphRuns(line);
    for (long i = 0; runs && i < CFArrayGetCount(runs); i++) {
      Ref run = CFArrayGetValueAtIndex(runs, i), used = CFDictionaryGetValue(CTRunGetAttributes(run), *font_key);
      if (!used || !(CTFontGetSymbolicTraits(used) & 1u << 13)) CTRunDraw(run, c, (CfRange){0, 0});          /* kCTFontColorGlyphsTrait */
    }
    CFRelease(c);
    for (size_t i = 0; i < w * h; i++) to[i] = pixels[4 * i + 3];
  }
  drop(space); drop(line); free(pixels);
  return c ? JSValueMakeBoolean(ctx, 1) : undefined(ctx);
}

/* ---------- pictures ---------- */
static Ref picture(Ctx ctx, Val v, double w, double h) {                     /* RGBA multiplied by alpha -> CGImage */
  size_t room;
  void *p = view(ctx, v, &room);
  if (!p || !(w >= 1 && h >= 1 && w <= 65536 && h <= 65536) || (double)room < w * h * 4) return NULL;
  Ref space = CGColorSpaceCreateDeviceRGB();
  Cg c = space ? CGBitmapContextCreate(p, (size_t)w, (size_t)h, 8, (size_t)w * 4, space, 1) : NULL;
  Ref image = c ? CGBitmapContextCreateImage(c) : NULL;                      /* a copy */
  drop(c); drop(space);
  return image;
}
NATIVE(n_encode) {
  UNUSED;
  if (count < 5 || !ready() || !encoding) return undefined(ctx);
  char *kind = utf8(ctx, args[3]);
  int jpeg = kind && !strcmp(kind, "jpeg");
  free(kind);
  double quality = number(ctx, args[4]);
  Ref image = picture(ctx, args[0], number(ctx, args[1]), number(ctx, args[2])), type = string(jpeg ? "public.jpeg" : "public.png"), options = NULL;
  void *data = CFDataCreateMutable(NULL, 0);
  Ref to = image && type && data ? CGImageDestinationCreateWithData(data, type, 1, NULL) : NULL;
  if (jpeg) { const void *keys[1] = {*quality_key}, *values[1] = {CFNumberCreate(NULL, 13, &quality)}; options = CFDictionaryCreate(NULL, keys, values, 1, dict_keys, dict_values); drop(values[0]); }          /* 13: double */
  int good = 0;
  if (to) { CGImageDestinationAddImage(to, image, options); good = CGImageDestinationFinalize(to); }
  Val v = good ? bytes(ctx, data) : undefined(ctx);
  drop(to); drop(options); drop(type); drop(image); drop(data);
  return v;
}

/* ---------- PDF ---------- */
/* The list: ['page', w, h] | ['save'] | ['restore'] | ['clip', q, path] | ['path', q, path, paint, tile] | ['image', q, bytes, w, h, dx, dy, dw, dh, smooth] | ['text', q, paint, x, y, text, font, size, bold, italic]
   path: as in ffi_jscanvas.c, in the coordinates of the matrix in q. paint: Float64Array 0 r g b a | 1 x0 y0 x1 y1 n (o r g b a)*n | 2 x0 y0 r0 x1 y1 r1 n (...) | 4 w h repeat-x repeat-y matrix6, tile: its pixels, multiplied by alpha. */
typedef struct { Cg c; int open, deep; double h; Ref space; } Doc;
typedef struct { Ref image; double w, h; } Tile;
static void tile_draw(void *info, Cg c) { const Tile *t = info; CGContextTranslateCTM(c, 0, t->h); CGContextScaleCTM(c, 1, -1); CGContextDrawImage(c, (CgRect){0, 0, t->w, t->h}, t->image); }          /* observed: the picture stands upside down */
static void tile_free(void *info) { Tile *t = info; drop(t->image); free(t); }
static int track(Cg c, const double *p, size_t n) {                          /* 0: nothing in it */
  static const int need[] = {2, 2, 6, 0, 4};
  size_t i = 0;
  CGContextBeginPath(c);
  while (i < n) {
    int k = (int)p[i];
    if (k < 0 || k > 4 || i + 1 + (size_t)need[k] > n) break;
    const double *v = p + i + 1;
    if (k == 0) CGContextMoveToPoint(c, v[0], v[1]); else if (k == 1) CGContextAddLineToPoint(c, v[0], v[1]); else if (k == 2) CGContextAddCurveToPoint(c, v[0], v[1], v[2], v[3], v[4], v[5]);
    else if (k == 4) CGContextAddQuadCurveToPoint(c, v[0], v[1], v[2], v[3]); else CGContextClosePath(c);
    i += 1 + (size_t)need[k];
  }
  return i > 0;
}
static void color(const Doc *d, const double *rgba, void (*set)(Cg, Ref)) {
  double v[4] = {rgba[0] / 255, rgba[1] / 255, rgba[2] / 255, rgba[3]};
  Ref one = CGColorCreate(d->space, v);
  if (one) set(d->c, one);
  drop(one);
}
static void state(const Doc *d, const double *q) {
  static const int blend[] = {0, 17, 18, 19, 20, 21, 22, 23, 24, 25, 27, 1, 2, 3, 4, 5, 6, 7, 9, 8, 10, 11, 12, 13, 14, 15, 16};          /* the numbers of OPS in jscanvas.js -> CGBlendMode */
  int op = (int)q[P_OP];
  CGContextSetAlpha(d->c, q[P_ALPHA]); CGContextSetBlendMode(d->c, op >= 0 && op < (int)(sizeof blend / sizeof *blend) ? blend[op] : 0);
  if (q[P_SA] > 0) {
    double v[4] = {q[P_SR] / 255, q[P_SG] / 255, q[P_SB] / 255, q[P_SA]};
    Ref one = CGColorCreate(d->space, v);
    CGContextSetShadowWithColor(d->c, (CgPoint){q[P_SX], -q[P_SY]}, q[P_SBLUR], one);
    drop(one);
  } else CGContextSetShadowWithColor(d->c, (CgPoint){0, 0}, 0, NULL);
}
static void gradient(const Doc *d, const double *p, size_t n) {
  size_t head = p[0] == 1 ? 6 : 8, k = n >= head ? (size_t)p[head - 1] : 0;
  if (!k || k > (n - head) / 5) return;
  double *v = malloc(k * 5 * sizeof *v);
  if (!v) return;
  for (size_t i = 0; i < k; i++) { const double *s = p + head + 5 * i; v[4 * k + i] = s[0]; for (int j = 0; j < 3; j++) v[4 * i + (size_t)j] = s[1 + j] / 255; v[4 * i + 3] = s[4]; }
  Ref g = CGGradientCreateWithColorComponents(d->space, v, v + 4 * k, k);
  if (g && p[0] == 1) CGContextDrawLinearGradient(d->c, g, (CgPoint){p[1], p[2]}, (CgPoint){p[3], p[4]}, 3);          /* 3: before the start and after the end too */
  else if (g) CGContextDrawRadialGradient(d->c, g, (CgPoint){p[1], p[2]}, p[3], (CgPoint){p[4], p[5]}, p[6], 3);
  drop(g); free(v);
}
static void pattern(Ctx ctx, const Doc *d, const double *p, Val bits, CgRect box) {      /* the box is filled, in the coordinates of the page */
  static const CgPatternCalls calls = {0, tile_draw, tile_free};
  Tile *t = calloc(1, sizeof *t);
  if (!t) return;
  t->w = p[1]; t->h = p[2]; t->image = picture(ctx, bits, t->w, t->h);
  if (!t->image) { free(t); return; }
  Ref one = CGPatternCreate(t, (CgRect){0, 0, t->w, t->h}, matrix(p + 5), p[3] != 0 ? t->w : box.w + t->w + 1, p[4] != 0 ? t->h : box.h + t->h + 1, 2, 1, &calls), space = CGColorSpaceCreatePattern(NULL);
  if (one && space) { double full = 1; CGContextSetFillColorSpace(d->c, space); CGContextSetFillPattern(d->c, one, &full); CGContextAddRect(d->c, box); CGContextFillPath(d->c); }
  if (!one) tile_free(t);
  drop(one); drop(space);
}
static void close_page(Doc *d) {
  if (!d->open) return;
  while (d->deep > 0) { CGContextRestoreGState(d->c); d->deep--; }
  CGContextRestoreGState(d->c); CGContextEndPage(d->c); d->open = 0;
}
static void one(Ctx ctx, Doc *d, const char *kind, const Val *v) {            /* v: what follows the name in the list */
  Cg c = d->c;
  if (!strcmp(kind, "page")) {
    CgRect box = {0, 0, number(ctx, v[0]), number(ctx, v[1])};
    close_page(d);
    CGContextBeginPage(c, &box); CGContextSaveGState(c); CGContextConcatCTM(c, (CgMatrix){1, 0, 0, -1, 0, box.h}); d->h = box.h; d->open = 1;
    return;
  }
  if (!d->open) return;
  if (!strcmp(kind, "save")) { CGContextSaveGState(c); d->deep++; return; }
  if (!strcmp(kind, "restore")) { if (d->deep > 0) { CGContextRestoreGState(c); d->deep--; } return; }
  const double *q = settings(ctx, v[0]), *p, *paint;
  size_t np, nq;
  if (!q) return;
  CgMatrix m = matrix(q + P_A);
  double det = m.a * m.d - m.b * m.c;
  if (!strcmp(kind, "clip")) {                                               /* stays until the restore; the matrix does not */
    p = view(ctx, v[1], &np);
    double *moved = malloc(np + sizeof *moved);
    if (!moved) return;
    for (size_t i = 0; i < np / 8;) { int k = (int)p[i], n = k == 2 ? 3 : k == 4 ? 2 : k == 3 ? 0 : 1; moved[i] = p[i]; i++; for (; n > 0 && i + 1 < np / 8; n--, i += 2) { moved[i] = m.a * p[i] + m.c * p[i + 1] + m.x; moved[i + 1] = m.b * p[i] + m.d * p[i + 1] + m.y; } }
    if (!track(c, moved, np / 8)) CGContextAddRect(c, (CgRect){0, 0, 0, 0});                          /* an empty path leaves nothing */
    if (q[P_EVENODD] != 0) CGContextEOClip(c); else CGContextClip(c);
    free(moved);
    return;
  }
  if (!(fabs(det) > 0) || !isfinite(det)) return;
  int stroke = q[P_STROKE] != 0;
  if (!strcmp(kind, "path")) {
    p = view(ctx, v[1], &np); paint = view(ctx, v[2], &nq);
    if (!p || !np || !paint || nq < 5 * 8) return;
    int plain = paint[0] == 0;
    if (plain) color(d, paint + 1, stroke ? CGContextSetStrokeColorWithColor : CGContextSetFillColorWithColor);
    state(d, q);
    if (stroke) pen(c, q);
    CGContextSaveGState(c); CGContextConcatCTM(c, m);
    if (track(c, p, np / 8)) {
      if (plain) { if (stroke) CGContextStrokePath(c); else if (q[P_EVENODD] != 0) CGContextEOFillPath(c); else CGContextFillPath(c); }
      else {
        if (stroke) CGContextReplacePathWithStrokedPath(c);
        if (!CGContextIsPathEmpty(c)) {
          if (paint[0] == 4 && nq >= 11 * 8) {                                /* a pattern keeps to the page */
            CgMatrix back = {m.d / det, -m.b / det, -m.c / det, m.a / det, (m.c * m.y - m.d * m.x) / det, (m.b * m.x - m.a * m.y) / det};
            CGContextConcatCTM(c, back);
            CgRect box = CGContextGetPathBoundingBox(c);
            if (!stroke && q[P_EVENODD] != 0) CGContextEOClip(c); else CGContextClip(c);
            pattern(ctx, d, paint, v[3], box);
          } else { if (!stroke && q[P_EVENODD] != 0) CGContextEOClip(c); else CGContextClip(c); gradient(d, paint, nq / 8); }
        }
      }
    }
    CGContextRestoreGState(c);
  } else if (!strcmp(kind, "image")) {
    Ref image = picture(ctx, v[1], number(ctx, v[2]), number(ctx, v[3]));
    double x = number(ctx, v[4]), y = number(ctx, v[5]), w = number(ctx, v[6]), h = number(ctx, v[7]), smooth = number(ctx, v[8]);
    if (!image) return;
    if (w < 0) { x += w; w = -w; }                                            /* observed: not mirrored */
    if (h < 0) { y += h; h = -h; }
    state(d, q);
    CGContextSaveGState(c); CGContextConcatCTM(c, m); CGContextSetInterpolationQuality(c, (int)smooth);
    CGContextTranslateCTM(c, x, y + h); CGContextScaleCTM(c, 1, -1); CGContextDrawImage(c, (CgRect){0, 0, w, h}, image);
    CGContextRestoreGState(c);
    drop(image);
  } else if (!strcmp(kind, "text")) {
    paint = view(ctx, v[1], &nq);
    Ref line = paint && nq >= 5 * 8 && paint[0] == 0 ? line_of(ctx, v + 4) : NULL;
    if (!line) return;
    color(d, paint + 1, stroke ? CGContextSetStrokeColorWithColor : CGContextSetFillColorWithColor);
    state(d, q);
    if (stroke) pen(c, q);
    CGContextSetTextDrawingMode(c, stroke);
    CGContextSaveGState(c); CGContextConcatCTM(c, m);
    begin_text(c, number(ctx, v[2]), number(ctx, v[3])); CTLineDraw(line, c);
    CGContextRestoreGState(c);
    drop(line);
  }
}
NATIVE(n_pdf) {
  UNUSED;
  if (count < 1 || !ready() || JSValueGetType(ctx, args[0]) != 5) return undefined(ctx);
  Obj list = (Obj)(uintptr_t)args[0];
  void *data = CFDataCreateMutable(NULL, 0);
  Ref to = data ? CGDataConsumerCreateWithCFData(data) : NULL;
  Doc d = {.space = CGColorSpaceCreateDeviceRGB()};
  Str length = JSStringCreateWithUTF8CString("length");
  double n = number(ctx, JSObjectGetProperty(ctx, list, length, NULL));
  JSStringRelease(length);
  for (unsigned i = 0; to && d.space && i < n; i++) {
    Val item = JSObjectGetPropertyAtIndex(ctx, list, i, NULL), v[11];
    if (!item || JSValueGetType(ctx, item) != 5) continue;
    for (unsigned k = 0; k < 11; k++) { v[k] = JSObjectGetPropertyAtIndex(ctx, (Obj)(uintptr_t)item, k, NULL); if (!v[k]) v[k] = undefined(ctx); }
    char *kind = utf8(ctx, v[0]);
    if (!d.c) {                                                               /* the first page gives the document its size */
      CgRect box = {0, 0, number(ctx, v[1]), number(ctx, v[2])};
      if (!kind || strcmp(kind, "page") || !(d.c = CGPDFContextCreate(to, &box, NULL))) { free(kind); break; }
    }
    if (kind) one(ctx, &d, kind, v + 1);
    free(kind);
  }
  if (d.c) { close_page(&d); CGPDFContextClose(d.c); CFRelease(d.c); }
  Val v = d.c ? bytes(ctx, data) : undefined(ctx);
  drop(to); drop(data); drop(d.space);
  return v;
}

void moc_jspdf_host(Ctx ctx, Obj canvas) {                                    /* adds to host.canvas */
  static const struct { const char *name; CallFn fn; } fns[] = {{"mask", n_mask}, {"encode", n_encode}, {"pdf", n_pdf}};
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) { Str s = JSStringCreateWithUTF8CString(fns[i].name); JSObjectSetProperty(ctx, canvas, s, JSObjectMakeFunctionWithCallback(ctx, s, fns[i].fn), 0, NULL); JSStringRelease(s); }
}
