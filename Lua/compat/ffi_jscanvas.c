/* ffi_jscanvas.c: the drawing half of `canvas` in a jscore context (docs/ORIGINAL-20261225.md, "jscore"); the objects a script sees are JavaScript: Lua/compat/jsnode/jscanvas.js. XtouchPR's own code.
   A canvas is an image object of the script (iOS/ImageObject.h, straight RGBA), found by the number ffi_jsmore.lua gave it, so every image function of the script works on it. Drawing is done here in software:
   paths of lines and cubic curves in canvas pixels, exact area coverage, colours multiplied by alpha while they are mixed. Letters are drawn with a coverage mask from ffi_jspdf.c, text widths come from Core Text on iOS.
     size(id) -> [w, h] | undefined   read(id, x, y, w, h, bytes)   write(id, bytes, dw, dh, x, y, sx, sy, sw, sh)   draw(id, path, params, paint, clip[, mask, x, y, w, h])   clip(w, h, path, params, old, new)
     hit(path, params, x, y) -> boolean   text(...), font(...): see n_text, n_font
   path: Float64Array of 0 x y (move), 1 x y (line), 2 x1 y1 x2 y2 x y (curve), 4 x1 y1 x y (quadratic curve), 3 (close). params: Float64Array, the P_ indexes below. paint: Float64Array, see Paint. clip: Uint8Array of w*h, coverage. */
#if !defined(__APPLE__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif
#include "compat.h"
#include "ffi_jscore.h"
#include "ffi_lock.h"
#include "ImageObject.h"
#include <dlfcn.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif
#define NATIVE(name) static Val name(Ctx ctx, Obj function, Obj self, size_t count, const Val args[], Val *exception)
#define UNUSED (void)function; (void)self; (void)exception; (void)count; (void)args
enum { P_STROKE, P_EVENODD, P_ALPHA, P_OP, P_HARD, P_WIDTH, P_CAP, P_JOIN, P_MITER, P_A, P_B, P_C, P_D, P_E, P_F, P_SR, P_SG, P_SB, P_SA, P_SBLUR, P_SX, P_SY, P_DASHOFF, P_NDASH, P_DASH };

static double num(Ctx ctx, size_t count, const Val args[], size_t i) { return i < count ? JSValueToNumber(ctx, args[i], NULL) : 0; }
static Val undefined(Ctx ctx) { return JSValueMakeUndefined(ctx); }
static Val fail(Ctx ctx, Val *exception, const char *m) {
  Str s = JSStringCreateWithUTF8CString(m);
  Val text = JSValueMakeString(ctx, s), made = NULL;
  JSStringRelease(s);
  s = JSStringCreateWithUTF8CString("Error");
  Val type = JSObjectGetProperty(ctx, JSContextGetGlobalObject(ctx), s, NULL);
  JSStringRelease(s);
  if (type && JSValueGetType(ctx, type) == 5 && JSObjectIsConstructor(ctx, (Obj)(uintptr_t)type)) made = JSObjectCallAsConstructor(ctx, (Obj)(uintptr_t)type, 1, &text, NULL);
  *exception = made ? made : text;
  return undefined(ctx);
}
static void *view(Ctx ctx, size_t count, const Val args[], size_t i, size_t *size) {
  Val error = NULL;
  *size = 0;
  if (i >= count || JSValueGetType(ctx, args[i]) != 5 || !JSObjectGetTypedArrayBytesPtr || !JSObjectGetTypedArrayByteLength || !JSObjectGetTypedArrayByteOffset) return NULL;
  Obj o = (Obj)(uintptr_t)args[i];
  size_t n = JSObjectGetTypedArrayByteLength(ctx, o, &error);
  unsigned char *p = error ? NULL : JSObjectGetTypedArrayBytesPtr(ctx, o, &error);
  if (!p || error) return NULL;
  *size = n;
  return p + JSObjectGetTypedArrayByteOffset(ctx, o, &error);
}

/* ---------- geometry ---------- */
#define BEND 0.05                                                            /* a piece of a curve is halved while its chord may be further away than this many pixels along x or y: gives the corners the original's circles have */
#define POINTS ((size_t)1 << 24)                                             /* of one path: the pieces of its curves would take gigabytes otherwise */
extern int moc_host_should_stop(void);
typedef struct { double x, y; } Pt;
typedef struct { Pt *p; size_t n, room; size_t *start; int *closed; size_t parts, partroom; int bad; } Lines;          /* polylines: part i is p[start[i]] .. p[start[i + 1] - 1] */
static void lines_free(Lines *l) { free(l->p); free(l->start); free(l->closed); memset(l, 0, sizeof *l); }
static void lines_begin(Lines *l) {
  if (l->parts + 2 > l->partroom) {
    size_t room = l->partroom ? l->partroom * 2 : 16;
    size_t *s = realloc(l->start, room * sizeof *s);
    if (s) l->start = s;
    int *c = realloc(l->closed, room * sizeof *c);
    if (c) l->closed = c;
    if (!s || !c) { l->bad = 1; return; }
    l->partroom = room;
  }
  l->start[l->parts] = l->n; l->closed[l->parts++] = 0; l->start[l->parts] = l->n;
}
static void lines_add(Lines *l, double x, double y) {
  if (l->bad || !l->parts) return;
  if (l->n == l->room) {
    if (l->n >= POINTS || moc_host_should_stop()) { l->bad = 1; return; }
    size_t room = l->room ? l->room * 2 : 64;
    Pt *p = realloc(l->p, room * sizeof *p);
    if (!p) { l->bad = 1; return; }
    l->p = p; l->room = room;
  }
  l->p[l->n].x = x; l->p[l->n++].y = y; l->start[l->parts] = l->n;
}
static size_t part_size(const Lines *l, size_t i) { return l->start[i + 1] - l->start[i]; }
static void curve(Lines *l, double x, double y, double x1, double y1, double x2, double y2, double x3, double y3, double near, int depth) {
  double bend = fmax(fmax(fabs(x - 2 * x1 + x2), fabs(y - 2 * y1 + y2)), fmax(fabs(x1 - 2 * x2 + x3), fabs(y1 - 2 * y2 + y3))) * 0.75;
  if (!(bend > near) || depth > 11) { lines_add(l, x3, y3); return; }
  double ax = (x + x1) / 2, ay = (y + y1) / 2, bx = (x1 + x2) / 2, by = (y1 + y2) / 2, cx = (x2 + x3) / 2, cy = (y2 + y3) / 2, dx = (ax + bx) / 2, dy = (ay + by) / 2, ex = (bx + cx) / 2, ey = (by + cy) / 2, mx = (dx + ex) / 2, my = (dy + ey) / 2;
  curve(l, x, y, ax, ay, dx, dy, mx, my, near, depth + 1);
  curve(l, mx, my, ex, ey, cx, cy, x3, y3, near, depth + 1);
}
static void flatten(const double *d, size_t n, Lines *l) {
  double x = 0, y = 0, mx = 0, my = 0;
  int open = 0;
  for (size_t i = 0; i < n && !l->bad;) {
    int op = (int)d[i];
    size_t need = op == 2 ? 7 : op == 4 ? 5 : op == 3 ? 1 : 3;
    if (i + need > n) break;
    if (op == 0) { x = mx = d[i + 1]; y = my = d[i + 2]; open = 0; }
    else {
      if (!open && op != 3) { lines_begin(l); lines_add(l, x, y); open = 1; }
      if (op == 1) { x = d[i + 1]; y = d[i + 2]; lines_add(l, x, y); }
      else if (op == 2 || op == 4) {
        double x1 = d[i + 1], y1 = d[i + 2], x2 = d[i + 3], y2 = d[i + 4], x3 = x2, y3 = y2;
        if (op == 2) { x3 = d[i + 5]; y3 = d[i + 6]; }
        else { x2 = x3 + (x1 - x3) * 2 / 3; y2 = y3 + (y1 - y3) * 2 / 3; x1 = x + (x1 - x) * 2 / 3; y1 = y + (y1 - y) * 2 / 3; }
        curve(l, x, y, x1, y1, x2, y2, x3, y3, BEND, 0);
        x = x3; y = y3;
      } else if (op == 3) { if (open) l->closed[l->parts - 1] = 1; x = mx; y = my; open = 0; }
    }
    i += need;
  }
}

/* The outline of a stroke. Works in the coordinates of the pen (before the transformation), one closed polygon for an open line, two for a closed one. */
typedef struct { Lines *out; double half, miter, near; int cap, join, thin; } Pen;
static void arc_to(Pen *p, Pt c, double from, double to) {                    /* the points after the first angle up to and including the second */
  double h = p->half;
  int n = (int)ceil(fabs(to - from) / (M_PI / 2) - 1e-9);
  double step = (to - from) / (n > 0 ? n : 1), k = 4.0 / 3 * tan(step / 4) * h;
  for (int i = 0; i < n; i++) {
    double a = from + step * i, b = a + step, ca = cos(a), sa = sin(a), cb = cos(b), sb = sin(b);
    curve(p->out, c.x + h * ca, c.y + h * sa, c.x + h * ca - k * sa, c.y + h * sa + k * ca, c.x + h * cb + k * sb, c.y + h * sb - k * cb, c.x + h * cb, c.y + h * sb, p->near, 0);
  }
}
static void side(Pen *p, Pt c, Pt u, Pt v, int first, int last) {             /* around c on the left of direction u, then of direction v */
  double h = p->half, cross = u.x * v.y - u.y * v.x, dot = u.x * v.x + u.y * v.y;
  Pt a = {c.x + u.y * h, c.y - u.x * h}, b = {c.x + v.y * h, c.y - v.x * h};
  if (first) { lines_add(p->out, b.x, b.y); return; }
  if (last) { lines_add(p->out, a.x, a.y); return; }
  lines_add(p->out, a.x, a.y);
  if (cross > 1e-12 || (fabs(cross) <= 1e-12 && dot < 0)) {                   /* the outer side of the turn (y grows downwards: left of the direction is -y) */
    if (p->join == 1) { double from = atan2(a.y - c.y, a.x - c.x), to = atan2(b.y - c.y, b.x - c.x); if (to < from) to += 2 * M_PI; arc_to(p, c, from, to); }
    else if (p->join == 0) {
      double cosine = sqrt(fmax(0, (1 + dot) / 2));                            /* of half the turning angle: 1 / cosine is the length of the miter by the width */
      if (cosine > 1e-9 && 1 / cosine <= p->miter) { double k = h / (1 + dot); lines_add(p->out, c.x + (u.y + v.y) * k, c.y - (u.x + v.x) * k); }
    }
  } else if (fabs(cross) > 1e-12) lines_add(p->out, c.x, c.y);                 /* the inner side goes through the corner itself */
  lines_add(p->out, b.x, b.y);
}
static void cap_at(Pen *p, Pt c, Pt u) {                                      /* the end of a line that arrives in direction u: from its left to its right side */
  double h = p->half;
  if (p->cap == 1) { double from = atan2(-u.x, u.y); arc_to(p, c, from, from + M_PI); }
  else if (p->cap == 2) { lines_add(p->out, c.x + (u.y + u.x) * h, c.y + (-u.x + u.y) * h); lines_add(p->out, c.x + (-u.y + u.x) * h, c.y + (u.x + u.y) * h); }
}
static void stroke_part(Pen *p, const Pt *in, size_t n, int closed) {
  Pt *q = malloc((n + 1) * 2 * sizeof *q), *u;
  if (!q) { p->out->bad = 1; return; }
  int cap = p->cap;
  size_t m = 0;
  for (size_t i = 0; i < n; i++) if (!m || in[i].x != q[m - 1].x || in[i].y != q[m - 1].y) q[m++] = in[i];
  if (closed) while (m > 1 && q[0].x == q[m - 1].x && q[0].y == q[m - 1].y) m--;
  u = q + n + 1;
  if (m == 1) {                                                               /* a point: only round and square ends show it */
    if (p->cap) { Pt right = {1, 0}, left = {-1, 0}; lines_begin(p->out); side(p, q[0], right, right, 1, 0); cap_at(p, q[0], right); side(p, q[0], left, left, 1, 0); cap_at(p, q[0], left); }
    free(q);
    return;
  }
  if (closed && m < 3) closed = 0;
  size_t segments = closed ? m : m - 1;
  for (size_t i = 0; i < segments; i++) { Pt a = q[i], b = q[(i + 1) % m]; double l = hypot(b.x - a.x, b.y - a.y); u[i].x = (b.x - a.x) / l; u[i].y = (b.y - a.y) / l; }
  if (p->thin && cap == 1) p->cap = 2;                                        /* too thin for a round end: a square one, as in the original */
  if (p->thin) {                                                              /* a line of at most one pixel: every piece by itself, without corners, as in the original */
    for (size_t i = 0; i < segments; i++) {
      Pt a = q[i], b = q[(i + 1) % m], back = {-u[i].x, -u[i].y};
      lines_begin(p->out);
      side(p, a, u[i], u[i], 1, 0); side(p, b, u[i], u[i], 0, 1);
      if (!closed && i == segments - 1) cap_at(p, b, u[i]);
      side(p, b, back, back, 1, 0); side(p, a, back, back, 0, 1);
      if (!closed && i == 0) cap_at(p, a, back);
    }
    p->cap = cap;
    free(q);
    return;
  }
  lines_begin(p->out);
  if (closed) {
    for (size_t i = 0; i < m; i++) side(p, q[i], u[(i + m - 1) % m], u[i], 0, 0);
    lines_begin(p->out);
    for (size_t k = m; k-- > 0;) { Pt a = {-u[k].x, -u[k].y}, b = {-u[(k + m - 1) % m].x, -u[(k + m - 1) % m].y}; side(p, q[k], a, b, 0, 0); }
  } else {
    for (size_t i = 0; i < m; i++) side(p, q[i], u[i ? i - 1 : 0], u[i < segments ? i : segments - 1], i == 0, i == m - 1);
    cap_at(p, q[m - 1], u[segments - 1]);
    for (size_t k = m; k-- > 0;) { Pt a = {-u[k < segments ? k : segments - 1].x, -u[k < segments ? k : segments - 1].y}, b = {-u[k ? k - 1 : 0].x, -u[k ? k - 1 : 0].y}; side(p, q[k], a, b, k == m - 1, k == 0); }
    Pt back = {-u[0].x, -u[0].y};
    cap_at(p, q[0], back);
  }
  free(q);
}
static void dash(const Lines *in, const double *d, size_t n, double offset, Lines *out) {
  double total = 0;
  for (size_t i = 0; i < n; i++) total += d[i];
  for (size_t part = 0; part < in->parts && !out->bad; part++) {
    size_t m = part_size(in, part), segments = in->closed[part] ? m : m - 1, k = 0;
    const Pt *p = in->p + in->start[part];
    double at = fmod(offset, total * 2), left;
    if (at < 0) at += total * 2;
    while (at >= d[k % n] && k < 2 * n) { at -= d[k % n]; k++; }
    left = d[k % n] - at;
    int on = !(k & 1);
    if (on) { lines_begin(out); lines_add(out, p[0].x, p[0].y); }
    for (size_t i = 0; i < segments && !out->bad && out->n < 500000; i++) {
      Pt a = p[i], b = p[(i + 1) % m];
      double l = hypot(b.x - a.x, b.y - a.y), done = 0;
      while (l - done > left && out->n < 500000) {
        done += left;
        double x = a.x + (b.x - a.x) * done / l, y = a.y + (b.y - a.y) * done / l;
        if (on) lines_add(out, x, y); else { lines_begin(out); lines_add(out, x, y); }
        on = !on; k++; left = d[k % n];
        if (left <= 0 && total <= 0) break;
      }
      left -= l - done;
      if (on) lines_add(out, b.x, b.y);
    }
  }
}
/* The polygons to fill for a path and its parameters; 0: no memory. */
static int shape(const double *path, size_t n, const double *q, size_t nq, Lines *out) {
  Lines flat = {0};
  flatten(path, n, &flat);
  if (!q[P_STROKE] || flat.bad) { *out = flat; return !flat.bad; }
  double a = q[P_A], b = q[P_B], c = q[P_C], d = q[P_D], e = q[P_E], f = q[P_F], det = a * d - b * c, scale = sqrt(fabs(det));
  memset(out, 0, sizeof *out);
  if (!(fabs(det) > 1e-300) || !(q[P_WIDTH] > 0)) { lines_free(&flat); return 1; }
  for (size_t i = 0; i < flat.n; i++) { double x = flat.p[i].x - e, y = flat.p[i].y - f; flat.p[i].x = (d * x - c * y) / det; flat.p[i].y = (a * y - b * x) / det; }
  size_t dashes = (size_t)q[P_NDASH];
  if (dashes && P_DASH + dashes <= nq) { Lines cut = {0}; dash(&flat, q + P_DASH, dashes, q[P_DASHOFF], &cut); lines_free(&flat); flat = cut; }
  Pen pen = {out, q[P_WIDTH] / 2, q[P_MITER], 0, (int)q[P_CAP], (int)q[P_JOIN], 0};
  pen.near = BEND / scale;
  pen.thin = q[P_WIDTH] * scale <= 1.0001;
  for (size_t i = 0; i < flat.parts && !flat.bad && !out->bad; i++) stroke_part(&pen, flat.p + flat.start[i], part_size(&flat, i), flat.closed[i]);
  for (size_t i = 0; i < out->n; i++) { double x = out->p[i].x, y = out->p[i].y; out->p[i].x = a * x + c * y + e; out->p[i].y = b * x + d * y + f; }
  int good = !flat.bad && !out->bad;
  lines_free(&flat);
  return good;
}

/* ---------- coverage ---------- */
typedef struct { int x, y, w, h; float *a; } Cover;                          /* coverage of the pixels x..x+w-1, y..y+h-1, whole numbers 0..255; a holds w + 2 floats a row while it is made */
static double near_by(double v) { return v < -1e12 ? -1e12 : v > 1e12 ? 1e12 : v; }
static void edge(Cover *m, Pt a, Pt b) {                                     /* adds the signed area between the edge and the right side of the box */
  if (a.y == b.y) return;
  float sign = 1;
  if (a.y > b.y) { Pt t = a; a = b; b = t; sign = -1; }
  double slope = (b.x - a.x) / (b.y - a.y);
  double top = a.y < 0 ? 0 : a.y, bottom = b.y > m->h ? m->h : b.y;
  size_t row = (size_t)m->w + 2;
  for (int y = (int)top; y < m->h && y < bottom; y++) {
    double y0 = top > y ? top : y, y1 = bottom < y + 1 ? bottom : y + 1;
    if (y1 <= y0) continue;
    double x0 = a.x + (y0 - a.y) * slope, x1 = a.x + (y1 - a.y) * slope, dy = y1 - y0;
    if (x0 > x1) { double t = x0; x0 = x1; x1 = t; }
    if (!(x1 - x0 < 1e15)) continue;                                         /* beyond every number that has a place here */
    float *r = m->a + row * (size_t)y;
    if (x0 >= m->w) continue;
    if (x1 <= 0) { r[0] += sign * (float)dy; continue; }
    if (x0 < 0 || x1 > m->w) {                                               /* cut at the sides: what is left of the box counts for the whole row, what is right of it for nothing */
      double all = x1 - x0, l = x0 < 0 ? dy * (0 - x0) / all : 0, rest = x1 > m->w ? dy * (x1 - m->w) / all : 0;
      r[0] += sign * (float)l; dy -= l + rest;
      if (x0 < 0) x0 = 0;
      if (x1 > m->w) x1 = m->w;
      if (dy <= 0) continue;
    }
    int i0 = (int)x0, i1 = (int)ceil(x1);
    if (i1 <= i0 + 1) { double mid = 1 - ((x0 + x1) / 2 - i0); r[i0] += sign * (float)(dy * mid); r[i0 + 1] += sign * (float)(dy * (1 - mid)); continue; }
    double per = dy / (x1 - x0), before = 0;                                 /* the edge crosses several pixels: the area left in each of them */
    for (int i = i0; i < i1; i++) {
      double l = x0 > i ? x0 : i, h = x1 < i + 1 ? x1 : i + 1, passed = (l - x0) * per, here = (h - l) * per, area = passed + here * (1 - ((l + h) / 2 - i));
      r[i] += sign * (float)(area - before); before = area;
    }
    r[i1] += sign * (float)(dy - before);
  }
}
static int upright(const Lines *l) {                                         /* one rectangle along the axes: the original rounds its coverage in another way */
  size_t n = l->parts == 1 ? l->n : 0;
  const Pt *p = l->p;
  if (n == 5 && p[4].x == p[0].x && p[4].y == p[0].y) n = 4;
  return n == 4 && ((p[0].x == p[1].x && p[1].y == p[2].y && p[2].x == p[3].x && p[3].y == p[0].y) || (p[0].y == p[1].y && p[1].x == p[2].x && p[2].y == p[3].y && p[3].x == p[0].x));
}
static int cover(const Lines *l, int evenodd, int hard, int W, int H, Cover *m) {
  double x0 = 1e300, y0 = 1e300, x1 = -1e300, y1 = -1e300;
  memset(m, 0, sizeof *m);
  for (size_t i = 0; i < l->n; i++) {
    double x = l->p[i].x, y = l->p[i].y;
    if (!isfinite(x) || !isfinite(y)) return 1;
    x0 = fmin(x0, x); x1 = fmax(x1, x); y0 = fmin(y0, y); y1 = fmax(y1, y);
  }
  x0 = floor(fmax(x0, 0)); y0 = floor(fmax(y0, 0)); x1 = ceil(fmin(x1, W)); y1 = ceil(fmin(y1, H));
  if (!(x1 > x0) || !(y1 > y0)) return 1;
  m->x = (int)x0; m->y = (int)y0; m->w = (int)(x1 - x0); m->h = (int)(y1 - y0);
  size_t row = (size_t)m->w + 2;
  float top = upright(l) ? 255 : 256;
  double rows = 0;
  if (!(m->a = calloc(row * (size_t)m->h, sizeof *m->a))) return 0;
  for (size_t i = 0; i < l->parts; i++) {
    const Pt *p = l->p + l->start[i];
    size_t n = part_size(l, i);
    for (size_t k = 0; k < n; k++) {
      Pt a = p[k], b = p[k + 1 < n ? k + 1 : 0];
      a.x = near_by(a.x - m->x); b.x = near_by(b.x - m->x); a.y = near_by(a.y - m->y); b.y = near_by(b.y - m->y);
      rows += 2 + fabs(b.y - a.y < m->h ? b.y - a.y : m->h);
      if (rows > 2e6) { rows = 0; if (moc_host_should_stop()) { free(m->a); m->a = NULL; return 0; } }
      edge(m, a, b);
    }
  }
  for (int y = 0; y < m->h; y++) {
    float *r = m->a + row * (size_t)y, *to = m->a + (size_t)m->w * (size_t)y;
    double sum = 0;
    for (int x = 0; x < m->w; x++) {
      sum += r[x];
      double v = fabs(sum);
      if (evenodd) { v = fmod(v, 2); if (v > 1) v = 2 - v; }
      if (v > 1) v = 1;
      v = hard ? (v > 1e-6 ? 255 : 0) : floor(v * top + 1e-3);
      to[x] = (float)(v > 255 ? 255 : v);
    }
  }
  return 1;
}

/* ---------- colours ---------- */
typedef struct { const double *d; size_t n; const Img *im; double steps; } Paint;          /* 0 r g b a | 1 x0 y0 x1 y1 m6 n (o r g b a)*n | 2 x0 y0 r0 x1 y1 r1 m6 n (...) | 3 id sx sy sw sh m6 repeat-x repeat-y smooth */
static size_t paint_need(const double *d, size_t n) {
  if (n < 1) return 1;
  size_t head = d[0] == 0 ? 5 : d[0] == 1 ? 12 : d[0] == 2 ? 14 : 15;
  if ((d[0] == 1 || d[0] == 2) && n >= head) { double k = d[head - 1]; if (!(k >= 0 && k < 1e6)) return (size_t)-1; return head + 5 * (size_t)k; }
  return head;
}
/* How the original draws a gradient, measured with 1000 of them on 2026-12-26: the way from the first to the last colour has 14, 30, 46, ... steps, the fewest that are not less than its length in pixels; each step has
   one colour, that of its middle; the exact value is made whole with these 16 x 16 limits, repeated from the upper left pixel that is drawn: the fraction above (limit + 0.5) / 256 is rounded up. */
static const unsigned char LIMIT[256] = {
  11, 67, 239, 105, 148, 56, 99, 12, 137, 79, 209, 101, 53, 248, 119, 39, 97, 191, 123, 6, 38, 183, 228, 120, 252, 157, 18, 145, 217, 75, 151, 177,
  213, 49, 163, 204, 250, 71, 143, 26, 50, 202, 111, 35, 171, 1, 59, 227, 141, 83, 29, 134, 91, 176, 194, 84, 224, 64, 181, 233, 87, 195, 107, 21,
  116, 242, 156, 58, 234, 113, 2, 130, 167, 96, 7, 127, 45, 135, 244, 165, 186, 8, 219, 104, 17, 210, 46, 247, 24, 154, 238, 190, 78, 222, 31, 70,
  54, 94, 42, 198, 170, 76, 146, 68, 214, 106, 57, 162, 16, 149, 100, 208, 236, 180, 138, 254, 121, 32, 188, 118, 178, 40, 206, 90, 251, 174, 4, 124,
  158, 80, 20, 66, 150, 230, 88, 14, 243, 136, 28, 142, 112, 62, 200, 37, 226, 110, 193, 218, 52, 0, 203, 102, 223, 74, 196, 232, 48, 216, 129, 73,
  166, 15, 133, 95, 172, 126, 44, 160, 60, 122, 168, 10, 85, 184, 23, 240, 51, 211, 34, 245, 72, 225, 182, 144, 22, 255, 98, 152, 246, 117, 147, 103,
  89, 153, 187, 140, 9, 108, 30, 82, 212, 192, 55, 33, 179, 65, 205, 3, 253, 61, 115, 47, 197, 249, 155, 237, 114, 5, 132, 229, 93, 221, 41, 169,
  201, 25, 231, 173, 86, 128, 63, 36, 92, 175, 69, 161, 13, 139, 81, 109, 131, 159, 77, 215, 19, 207, 164, 220, 189, 43, 241, 125, 199, 27, 185, 235
};
static double steps_of(const double *d) {                                    /* for a paint of kind 1 or 2 */
  const double *m = d + (d[0] == 1 ? 5 : 7);
  double det = m[0] * m[3] - m[1] * m[2], x = d[0] == 1 ? d[3] - d[1] : d[4] - d[1], y = d[0] == 1 ? d[4] - d[2] : d[5] - d[2], length = hypot(m[3] * x - m[2] * y, m[0] * y - m[1] * x) / fabs(det);          /* m leads from the canvas to the gradient */
  if (d[0] == 2) length += fabs(d[6] - d[3]) / sqrt(fabs(det));
  return length < 1e4 ? 16 * fmax(1, ceil((length + 2 - 1e-6) / 16)) - 2 : 1e4;
}
static void stop_color(const Paint *p, const double *s, size_t n, double t, float *o) {      /* between the two neighbours, before the multiplication by alpha */
  size_t i = 0;
  if (!n) { o[0] = o[1] = o[2] = o[3] = 0; return; }
  if (t > 0 && t < 1) t = (fmax(1, ceil(t * p->steps - 1e-6)) - 0.5) / p->steps;
  while (i < n && s[i * 5] <= t) i++;
  const double *a = s + (i ? i - 1 : 0) * 5, *b = s + (i < n ? i : n - 1) * 5;
  double k = b[0] > a[0] ? (t - a[0]) / (b[0] - a[0]) : 0, alpha;
  if (k < 0) k = 0;
  if (k > 1) k = 1;
  alpha = a[4] + (b[4] - a[4]) * k;
  for (int c = 0; c < 3; c++) o[c] = (float)((a[c + 1] + (b[c + 1] - a[c + 1]) * k) * alpha);
  o[3] = (float)(alpha * 255);
}
static void texel(const Img *im, int x, int y, float *o) {
  const unsigned char *p = im->rgba + ((size_t)y * (size_t)im->w + (size_t)x) * 4;
  float a = p[3];
  for (int c = 0; c < 3; c++) o[c] = a == 255 ? p[c] : (float)((p[c] * (unsigned)p[3] + 127) / 255);
  o[3] = a;
}
static int fold(int v, int n) { return v < 0 ? 0 : v >= n ? n - 1 : v; }
/* How the original enlarges a picture: only near the border of two source pixels are they mixed, in steps of 1/8 of a pixel. *first: the left pixel; the answer is the share of the one after it. */
static float near_edge(double u, double *first) {
  static const float share[9] = {0, 0.0625f, 0.125f, 0.25f, 0.5f, 0.75f, 0.875f, 0.9375f, 1};
  double e = floor(u + 0.5);
  int k = (int)floor((u - e) * 8 + 0.5 + 1e-6);
  *first = e - 1;
  return share[(k < -4 ? -4 : k > 4 ? 4 : k) + 4];
}
static void paint_at(const Paint *p, double x, double y, float *o) {
  const double *d = p->d;
  if (d[0] == 0) { for (int c = 0; c < 3; c++) o[c] = (float)(d[c + 1] * d[4]); o[3] = (float)(d[4] * 255); return; }
  if (d[0] == 1) {
    const double *m = d + 5;
    double u = m[0] * x + m[2] * y + m[4], v = m[1] * x + m[3] * y + m[5], dx = d[3] - d[1], dy = d[4] - d[2], l = dx * dx + dy * dy;
    stop_color(p, d + 12, (size_t)d[11], l > 0 ? ((u - d[1]) * dx + (v - d[2]) * dy) / l : u < d[1] ? 0 : 1, o);
    return;
  }
  if (d[0] == 2) {
    const double *m = d + 7;
    double u = m[0] * x + m[2] * y + m[4], v = m[1] * x + m[3] * y + m[5], cx = d[4] - d[1], cy = d[5] - d[2], dr = d[6] - d[3], px = u - d[1], py = v - d[2];
    double a = cx * cx + cy * cy - dr * dr, b = px * cx + py * cy + d[3] * dr, c = px * px + py * py - d[3] * d[3], t[2];
    int n = 0;
    o[0] = o[1] = o[2] = o[3] = 0;
    if (cx == 0 && cy == 0 && dr == 0) return;
    if (fabs(a) < 1e-12) { if (b == 0) return; t[n++] = c / (2 * b); }
    else { double q = b * b - a * c; if (q < 0) return; q = sqrt(q); t[0] = (b + q) / a; t[1] = (b - q) / a; if (t[0] < t[1]) { double s = t[0]; t[0] = t[1]; t[1] = s; } n = 2; }
    for (int i = 0; i < n; i++) if (d[3] + t[i] * dr >= 0) { stop_color(p, d + 14, (size_t)d[13], t[i], o); return; }          /* the largest circle through the point whose radius is not negative */
    return;
  }
  const double *m = d + 6;
  double u = m[0] * x + m[2] * y + m[4], v = m[1] * x + m[3] * y + m[5];     /* in the source rectangle, pixels */
  int sx = (int)d[2], sy = (int)d[3], sw = (int)d[4], sh = (int)d[5], rx = d[12] != 0, ry = d[13] != 0;
  if ((!rx && d[0] == 4 && (u < 0 || u >= sw)) || (!ry && d[0] == 4 && (v < 0 || v >= sh))) { o[0] = o[1] = o[2] = o[3] = 0; return; }       /* a pattern that does not repeat ends */
  if (rx) u -= floor(u / sw) * sw;                                           /* the copies of a pattern do not mix with each other */
  if (ry) v -= floor(v / sh) * sh;
  if (!d[14]) { texel(p->im, sx + fold((int)floor(u), sw), sy + fold((int)floor(v), sh), o); return; }
  double fu, fv;
  float a = near_edge(u, &fu), b = near_edge(v, &fv), q[4][4];
  if (fu < 0 || fu + 1 >= sw) a = 0;                                         /* at the side of the picture there is no neighbour */
  if (fv < 0 || fv + 1 >= sh) b = 0;
  if (a == 0 && b == 0) { texel(p->im, sx + fold((int)fu, sw), sy + fold((int)fv, sh), o); return; }
  for (int i = 0; i < 4; i++) texel(p->im, sx + fold((int)fu + (i & 1), sw), sy + fold((int)fv + (i >> 1), sh), q[i]);
  for (int c = 0; c < 4; c++) {
    o[c] = (q[0][c] * (1 - a) + q[1][c] * a) * (1 - b) + (q[2][c] * (1 - a) + q[3][c] * a) * b;
    if (a > 0 && a < 1 && b > 0 && b < 1) o[c] = floorf(o[c] + 1e-3f);          /* observed: mixed along both axes, the value is cut; along one, rounded (by the caller) */
  }
}

/* ---------- mixing ---------- */
enum { OVER, COPY, IN, OUT, ATOP, DEST_OVER, DEST_IN, DEST_OUT, DEST_ATOP, XOR, LIGHTER, MULTIPLY, SCREEN, OVERLAY, DARKEN, LIGHTEN, DODGE, BURN, HARD, SOFT, DIFFERENCE, EXCLUSION, HUE, SATURATION, COLOR, LUMINOSITY, CLEAR, DARKER };
static float lum(const float *c) { return 0.3f * c[0] + 0.59f * c[1] + 0.11f * c[2]; }
static float sat(const float *c) { return fmaxf(c[0], fmaxf(c[1], c[2])) - fminf(c[0], fminf(c[1], c[2])); }
static void set_lum(float *c, float l) {
  float d = l - lum(c);
  for (int i = 0; i < 3; i++) c[i] += d;
  float m = lum(c), lo = fminf(c[0], fminf(c[1], c[2])), hi = fmaxf(c[0], fmaxf(c[1], c[2]));
  if (lo < 0 && m > lo) for (int i = 0; i < 3; i++) c[i] = m + (c[i] - m) * m / (m - lo);
  if (hi > 1 && hi > m) for (int i = 0; i < 3; i++) c[i] = m + (c[i] - m) * (1 - m) / (hi - m);
}
static void set_sat(float *c, float s) {
  float lo = fminf(c[0], fminf(c[1], c[2])), hi = fmaxf(c[0], fmaxf(c[1], c[2]));
  for (int i = 0; i < 3; i++) c[i] = hi > lo ? (c[i] - lo) * s / (hi - lo) : 0;
}
/* The channels are whole numbers 0..255 multiplied by alpha. As the original answers: one product is rounded up, a sum of products rounded down. */
static int up(int a, int b) { return (a * b + 254) / 255; }
static int down(int a, int b, int c, int d) { return (a * b + c * d) / 255; }
static float blend(int op, float s, float d, float sa, float da) {           /* sa * da * B(backdrop, source) of the multiplied values */
  switch (op) {
    case MULTIPLY: return s * d;
    case SCREEN: return s * da + d * sa - s * d;
    case OVERLAY: return 2 * d <= da ? 2 * s * d : sa * da - 2 * (da - d) * (sa - s);
    case DARKEN: return fminf(s * da, d * sa);
    case LIGHTEN: return fmaxf(s * da, d * sa);
    case DODGE: return d <= 0 ? 0 : s >= sa ? 255 * 255 : d * sa * sa / (sa - s);                 /* not cut at 1 here: only the sum below is */
    case BURN: return d >= da ? sa * da : s <= 0 ? -255 * 255 : sa * da - (da - d) * sa * sa / s;
    case HARD: return 2 * s <= sa ? 2 * s * d : sa * da - 2 * (da - d) * (sa - s);
    case SOFT: return da > 0 ? (sa - 2 * s) * d * d / da + 2 * s * d : 0;
    case DIFFERENCE: return fabsf(s * da - d * sa);
    case EXCLUSION: return s * da + d * sa - 2 * s * d;
    default: return s * da;
  }
}
static void mix(int op, const int *s, const int *d, int *o) {
  int sa = s[3], da = d[3], na = 255 - sa, nd = 255 - da;
  for (int c = 0; c < 4; c++) switch (op) {
    case OVER: o[c] = s[c] + d[c] * na / 255; break;
    case COPY: o[c] = s[c]; break;
    case IN: o[c] = up(s[c], da); break;
    case OUT: o[c] = up(s[c], nd); break;
    case ATOP: o[c] = down(s[c], da, d[c], na); break;
    case DEST_OVER: o[c] = d[c] + s[c] * nd / 255; break;
    case DEST_IN: o[c] = up(d[c], sa); break;
    case DEST_OUT: o[c] = up(d[c], na); break;
    case DEST_ATOP: o[c] = down(s[c], nd, d[c], sa); break;
    case XOR: o[c] = down(s[c], nd, d[c], na); break;
    case LIGHTER: o[c] = s[c] + d[c] > 255 ? 255 : s[c] + d[c]; break;
    default: o[c] = 0;
  }
  if (op < MULTIPLY || op == CLEAR) return;
  if (op >= HUE) {
    float cs[3], cd[3], b[3];
    for (int c = 0; c < 3; c++) { cs[c] = sa ? (float)s[c] / (float)sa : 0; cd[c] = da ? (float)d[c] / (float)da : 0; }
    if (op == HUE) { memcpy(b, cs, sizeof b); set_sat(b, sat(cd)); set_lum(b, lum(cd)); }
    else if (op == SATURATION) { memcpy(b, cd, sizeof b); set_sat(b, sat(cs)); set_lum(b, lum(cd)); }
    else if (op == COLOR) { memcpy(b, cs, sizeof b); set_lum(b, lum(cd)); }
    else { memcpy(b, cd, sizeof b); set_lum(b, lum(cs)); }
    o[3] = sa + up(da, na);
    for (int c = 0; c < 3; c++) o[c] = (int)(((float)(s[c] * nd + d[c] * na) + b[c] * (float)(sa * da)) / 255 + 1e-3f);
    return;
  }
  o[3] = sa + da * na / 255;
  for (int c = 0; c < 3; c++) {
    float v = ((float)(s[c] * nd + d[c] * na) + blend(op, (float)s[c], (float)d[c], (float)sa, (float)da)) / 255 + 1e-3f;
    o[c] = v < 0 ? 0 : v > (float)o[3] ? o[3] : (int)v;
  }
}

/* The straight bytes of an image hold the multiplied value exactly: rounding (p * 255 / a) and back gives p again. */
static void load(const unsigned char *p, int *o) { int a = p[3]; for (int c = 0; c < 3; c++) o[c] = a == 255 ? p[c] : (p[c] * a + 127) / 255; o[3] = a; }
static void store(unsigned char *p, const int *v) {
  int a = v[3];
  if (a <= 0) { memset(p, 0, 4); return; }
  if (a > 255) a = 255;
  for (int c = 0; c < 3; c++) { int s = v[c] < 0 ? 0 : v[c] > a ? a : v[c]; p[c] = (unsigned char)(a == 255 ? s : (s * 255 + a / 2) / a); }
  p[3] = (unsigned char)a;
}
typedef struct { const double *path, *q, *paint; size_t npath, nq, npaint; const unsigned char *clip, *mask; int box[4]; } Job;                 /* mask: the coverage of box (x y w h), in place of a path */
/* Mean of the source over blocks of fx * fy pixels, for pictures drawn much smaller; NULL: not needed or no memory (then plain interpolation). */
static Img *shrunk(const Img *im, double *d) {
  double m0 = d[6] * d[6] + d[8] * d[8], m1 = d[7] * d[7] + d[9] * d[9];
  double sx = fmax(1, sqrt(m0)), sy = fmax(1, sqrt(m1));                      /* source pixels per canvas pixel along the two axes of the picture */
  if (!d[14] || d[0] == 4 || (sx <= 1.0001 && sy <= 1.0001)) return NULL;
  int X = (int)d[2], Y = (int)d[3], W = (int)d[4], H = (int)d[5], w = (int)fmax(1, floor(W / sx + 0.5)), h = (int)fmax(1, floor(H / sy + 0.5));
  Img *o = calloc(1, sizeof *o);
  float *line = o ? malloc((size_t)w * 4 * sizeof *line) : NULL, *across = o ? malloc((size_t)w * 4 * sizeof *across) : NULL;
  if (!o || !line || !across || !(o->rgba = malloc((size_t)w * (size_t)h * 4))) { free(across); free(line); free(o); return NULL; }
  o->w = w; o->h = h;
  int last = -1;
  double fx = (double)W / w, fy = (double)H / h;
  for (int y = 0; y < h; y++) {
    double y0 = y * fy, y1 = (y + 1) * fy;
    memset(line, 0, (size_t)w * 4 * sizeof *line);
    for (int v = (int)y0; v < H && v < y1; v++) {
      double hv = fmin(y1, v + 1) - fmax(y0, v);
      if (hv <= 1e-9) continue;
      if (v != last) {                                                       /* a source line made narrower: whole numbers, as in the original */
        memset(across, 0, (size_t)w * 4 * sizeof *across); last = v;
        for (int x = 0; x < w; x++) {
          double x0 = x * fx, x1 = (x + 1) * fx;
          for (int u = (int)x0; u < W && u < x1; u++) {
            double k = fmin(x1, u + 1) - fmax(x0, u);
            float t[4];
            if (k <= 1e-9) continue;
            texel(im, X + u, Y + v, t);
            for (int c = 0; c < 4; c++) across[x * 4 + c] += (float)(t[c] * k);
          }
          for (int c = 0; c < 4; c++) across[x * 4 + c] = floorf(across[x * 4 + c] / (float)fx + 0.5f);
        }
      }
      for (int x = 0; x < w * 4; x++) line[x] += across[x] * (float)hv;
    }
    for (int x = 0; x < w; x++) { int q[4]; for (int c = 0; c < 4; c++) q[c] = (int)(line[x * 4 + c] / (float)fy + 0.5f); store(o->rgba + ((size_t)y * (size_t)w + (size_t)x) * 4, q); }
  }
  free(line); free(across);
  d[2] = d[3] = 0; d[4] = w; d[5] = h;
  for (int i = 6; i < 11; i += 2) { d[i] /= fx; d[i + 1] /= fy; }
  return o;
}
static void blur_line(float *p, size_t n, size_t step, const float *k, int r, float *t) {
  for (size_t i = 0; i < n; i++) t[i] = p[i * step];
  for (size_t i = 0; i < n; i++) {
    double s = 0;
    for (int j = -r; j <= r; j++) { ptrdiff_t at = (ptrdiff_t)i + j; if (at >= 0 && at < (ptrdiff_t)n) s += t[at] * k[j + r]; }
    p[i * step] = (float)s;
  }
}
static void box_line(float *p, size_t n, size_t step, int r, float *t) {      /* mean of 2 r + 1 values */
  double s = 0;
  for (size_t i = 0; i < n; i++) t[i] = p[i * step];
  for (size_t i = 0; i < n && i <= (size_t)r; i++) s += t[i];
  for (size_t i = 0; i < n; i++) {
    p[i * step] = (float)(s / (2 * r + 1));
    if (i + (size_t)r + 1 < n) s += t[i + (size_t)r + 1];
    if (i >= (size_t)r) s -= t[i - (size_t)r];
  }
}
static int blur(float *a, int w, int h, double sigma) {
  if (sigma > 30) {                                                          /* wide: three means one after the other look the same and do not get slower with the width */
    float *t = malloc((size_t)(w > h ? w : h) * sizeof *t);
    int r = (int)(sigma * 0.85);
    if (!t) return 0;
    for (int i = 0; i < 3; i++) {
      for (int y = 0; y < h; y++) box_line(a + (size_t)y * (size_t)w, (size_t)w, 1, r, t);
      for (int x = 0; x < w; x++) box_line(a + x, (size_t)h, (size_t)w, r, t);
    }
    free(t);
    return 1;
  }
  int r = (int)ceil(sigma * 2 - 1e-9);                                       /* the original's kernel ends at twice sigma */
  float *k = malloc((size_t)(2 * r + 1) * sizeof *k), *t = malloc((size_t)(w > h ? w : h) * sizeof *t);
  double sum = 0;
  if (!k || !t) { free(k); free(t); return 0; }
  for (int i = -r; i <= r; i++) sum += k[i + r] = (float)exp(-i * i / (2 * sigma * sigma));
  for (int i = 0; i <= 2 * r; i++) k[i] = (float)(k[i] / sum);
  for (int y = 0; y < h; y++) blur_line(a + (size_t)y * (size_t)w, (size_t)w, 1, k, r, t);
  for (int x = 0; x < w; x++) blur_line(a + x, (size_t)h, (size_t)w, k, r, t);
  free(k); free(t);
  return 1;
}
static void put(Img *im, int x, int y, const int *s, int k, int op) {        /* source colour s, coverage k 0..255 */
  unsigned char *p = im->rgba + ((size_t)y * (size_t)im->w + (size_t)x) * 4;
  int d[4], o[4], t[4];
  if (k <= 0) return;
  load(p, d);
  if (op == CLEAR) for (int c = 0; c < 4; c++) o[c] = up(d[c], 255 - k);
  else if (k >= 255) mix(op, s, d, o);
  else if ((op == OVER && s[3] < 255) || op == DEST_OVER || op == LIGHTER || op == ATOP || op == XOR || op == DEST_OUT) { for (int c = 0; c < 4; c++) t[c] = up(s[c], k); mix(op, t, d, o); }
  else { mix(op, s, d, o); for (int c = 0; c < 4; c++) o[c] = down(o[c], k, d[c], 255 - k); }
  store(p, o);
}
static int covered(const Job *j, const Lines *l, int dx, int dy, int W, int H, Cover *c) {      /* the coverage of what is drawn, moved */
  if (!j->mask) return cover(l, j->q[P_EVENODD] != 0, j->q[P_HARD] != 0, W, H, c);
  memset(c, 0, sizeof *c);
  int x0 = j->box[0] + dx, y0 = j->box[1] + dy, x1 = x0 + j->box[2], y1 = y0 + j->box[3], x, y;
  if (x0 < 0) x0 = 0;
  if (y0 < 0) y0 = 0;
  if (x1 > W) x1 = W;
  if (y1 > H) y1 = H;
  if (x1 <= x0 || y1 <= y0) return 1;
  c->x = x0; c->y = y0; c->w = x1 - x0; c->h = y1 - y0;
  if (!(c->a = malloc((size_t)c->w * (size_t)c->h * sizeof *c->a))) return 0;
  for (y = 0; y < c->h; y++) for (x = 0; x < c->w; x++) c->a[(size_t)y * (size_t)c->w + (size_t)x] = j->mask[(size_t)(y0 + y - dy - j->box[1]) * (size_t)j->box[2] + (size_t)(x0 + x - dx - j->box[0])];
  return 1;
}
static const char *paint_all(Img *im, const Job *j, const Img *source) {
  const double *q = j->q;
  Lines l;
  double *own = NULL;
  Img *small = NULL;
  Paint p = {j->paint, j->npaint, source, 0};
  const char *error = NULL;
  float alpha = (float)q[P_ALPHA];
  int op = (int)q[P_OP];
  if (!shape(j->path, j->npath, q, j->nq, &l)) { lines_free(&l); return "not enough memory"; }
  if (p.d[0] == 1 || p.d[0] == 2) p.steps = steps_of(p.d);
  if (p.d[0] >= 3 && (own = malloc(j->npaint * sizeof *own))) { memcpy(own, p.d, j->npaint * sizeof *own); if ((small = shrunk(source, own))) { p.d = own; p.im = small; } }
  if (q[P_SA] > 0 && (q[P_SBLUR] > 0 || q[P_SX] != 0 || q[P_SY] != 0)) {
    double sigma = fmin(q[P_SBLUR] / 2, 500), sx = j->mask ? floor(q[P_SX] + 0.5) : q[P_SX], sy = j->mask ? floor(q[P_SY] + 0.5) : q[P_SY];          /* observed: the shadow of letters stands at whole pixels */
    int m = (int)ceil(sigma * 2) + 1;
    Cover c;
    for (size_t i = 0; i < l.n; i++) { l.p[i].x += sx + m; l.p[i].y += sy + m; }
    if (fabs(sx) > 1e6 || fabs(sy) > 1e6) c.a = NULL; else if (!covered(j, &l, j->mask ? (int)sx + m : 0, j->mask ? (int)sy + m : 0, im->w + 2 * m, im->h + 2 * m, &c)) error = "not enough memory";
    else if (c.a) {
      int w = c.w + 2 * m, h = c.h + 2 * m;
      float *a = calloc((size_t)w * (size_t)h, sizeof *a);
      if (!a) error = "not enough memory";
      else {
        for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
          float k = c.a[(size_t)y * (size_t)c.w + (size_t)x], s[4];
          if (k <= 0) continue;
          paint_at(&p, c.x + x - m - sx + 0.5, c.y + y - m - sy + 0.5, s);
          a[(size_t)(y + m) * (size_t)w + (size_t)(x + m)] = k / 255 * s[3] / 255 * alpha;
        }
        if (sigma > 0 && !blur(a, w, h, sigma)) error = "not enough memory";
        int s[4] = {(int)(q[P_SR] * q[P_SA] + 0.5), (int)(q[P_SG] * q[P_SA] + 0.5), (int)(q[P_SB] * q[P_SA] + 0.5), (int)(255 * q[P_SA] + 0.5)};
        for (int y = 0; y < h && !error; y++) for (int x = 0; x < w; x++) {
          int tx = c.x + x - 2 * m, ty = c.y + y - 2 * m;
          if (tx < 0 || ty < 0 || tx >= im->w || ty >= im->h) continue;
          float k = a[(size_t)y * (size_t)w + (size_t)x];
          if (j->clip) k = k * j->clip[(size_t)ty * (size_t)im->w + (size_t)tx] / 255;
          put(im, tx, ty, s, (int)(k * 255 + 0.5f), op == COPY ? OVER : op);
        }
        free(a);
      }
      free(c.a);
    }
    for (size_t i = 0; i < l.n; i++) { l.p[i].x -= sx + m; l.p[i].y -= sy + m; }
  }
  Cover c;
  if (!error && !covered(j, &l, 0, 0, im->w, im->h, &c)) error = "not enough memory";
  if (!error && c.a) {
    float t[4];
    int s[4], whole = (int)(alpha * 255 + 0.5f);
    if (p.d[0] == 0) { paint_at(&p, 0, 0, t); for (int i = 0; i < 4; i++) s[i] = (int)(t[i] * alpha + 0.5f); }
    int plain = op == OVER && whole == 255 && (p.d[0] == 0 ? s[3] == 255 : p.d[0] == 3), dx = 0, dy = 0;          /* opaque pixels simply take the place of the old ones */
    unsigned char one[4] = {0, 0, 0, 255};
    if (plain && p.d[0] == 0) for (int i = 0; i < 3; i++) one[i] = (unsigned char)s[i];
    if (plain && p.d[0] == 3) {                                              /* a picture in its own size at a whole place */
      const double *m = p.d + 6;
      plain = m[0] == 1 && m[1] == 0 && m[2] == 0 && m[3] == 1 && m[4] == floor(m[4]) && m[5] == floor(m[5]) && fabs(m[4]) < 1e6 && fabs(m[5]) < 1e6;
      if (plain) { dx = (int)(m[4] + p.d[2]) + c.x; dy = (int)(m[5] + p.d[3]) + c.y; }
    }
    for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
      int k = (int)c.a[(size_t)y * (size_t)c.w + (size_t)x];
      if (plain && k == 255 && !j->clip) {
        const unsigned char *from = one;
        if (p.d[0] == 3) { int u = x + dx, v = y + dy; from = u >= 0 && v >= 0 && u < p.im->w && v < p.im->h ? p.im->rgba + ((size_t)v * (size_t)p.im->w + (size_t)u) * 4 : NULL; }
        if (from && from[3] == 255) { memcpy(im->rgba + ((size_t)(c.y + y) * (size_t)im->w + (size_t)(c.x + x)) * 4, from, 4); continue; }
      }
      if (j->clip) k = k * j->clip[(size_t)(c.y + y) * (size_t)im->w + (size_t)(c.x + x)] / 255;
      if (k <= 0) continue;
      if (p.steps > 0) {
        paint_at(&p, c.x + x + 0.5, c.y + y + 0.5, t);
        for (int i = 0; i < 4; i++) s[i] = (int)(t[i] * alpha + 1 + 1e-4f - (LIMIT[(y & 15) * 16 + (x & 15)] + 0.5f) / 256);
      } else if (p.d[0] != 0) { paint_at(&p, c.x + x + 0.5, c.y + y + 0.5, t); for (int i = 0; i < 4; i++) s[i] = up((int)(t[i] + 0.5f), whole); }
      put(im, c.x + x, c.y + y, s, k, op);
    }
    free(c.a);
  }
  if (small) { free(small->rgba); free(small); }
  free(own); lines_free(&l);
  return error;
}

/* ---------- natives ---------- */
typedef struct { double id, other; const Job *job; unsigned char *bytes; size_t size; int v[9], w, h, found; const char *error; int kind; } Call;
static Img *image_of(lua_State *L, double id) {                               /* leaves the image on the stack; NULL: destroyed or none */
  if (lua_getfield(L, LUA_REGISTRYINDEX, "moc.js.handles") != LUA_TTABLE) return NULL;
  lua_rawgeti(L, -1, (lua_Integer)id);
  Img *im = luaL_testudata(L, -1, IMG_MT);
  return im && im->rgba ? moc_img_live(L, -1) : NULL;
}
static int run(lua_State *L) {
  Call *c = lua_touserdata(L, 1);
  luaL_checkstack(L, 8, NULL);
  Img *im = image_of(L, c->id);
  if (!im) { c->error = "the canvas is gone"; return 0; }
  c->found = 1; c->w = im->w; c->h = im->h;
  const int *v = c->v;
  if (c->kind == 1) {                                                         /* read x y w h */
    for (int y = 0; y < v[3]; y++) for (int x = 0; x < v[2]; x++) {
      long tx = (long)v[0] + x, ty = (long)v[1] + y;
      unsigned char *to = c->bytes + ((size_t)y * (size_t)v[2] + (size_t)x) * 4;
      if (tx < 0 || ty < 0 || tx >= im->w || ty >= im->h) { memset(to, 0, 4); continue; }
      const unsigned char *p = im->rgba + ((size_t)ty * (size_t)im->w + (size_t)tx) * 4;
      if (p[3]) memcpy(to, p, 4); else memset(to, 0, 4);
    }
  } else if (c->kind == 2) {                                                  /* write dw dh x y sx sy sw sh */
    im->opaque = 0;
    for (int y = v[5]; y < v[5] + v[7]; y++) for (int x = v[4]; x < v[4] + v[6]; x++) {
      long tx = (long)v[2] + x, ty = (long)v[3] + y;
      if (tx < 0 || ty < 0 || tx >= im->w || ty >= im->h) continue;
      int d[4];
      load(c->bytes + ((size_t)y * (size_t)v[0] + (size_t)x) * 4, d);
      store(im->rgba + ((size_t)ty * (size_t)im->w + (size_t)tx) * 4, d);
    }
  } else if (c->kind == 3) {
    const Img *source = NULL;
    Img copy;
    unsigned char *twin = NULL;
    if (c->job->paint[0] >= 3) {
      const double *d = c->job->paint;
      source = image_of(L, d[1]);
      if (!source) { c->error = "the image is gone"; return 0; }
      if (!(d[2] >= 0 && d[3] >= 0 && d[4] >= 1 && d[5] >= 1 && d[2] + d[4] <= source->w && d[3] + d[5] <= source->h)) { c->error = "the source rectangle is outside the image"; return 0; }
      if (source == im) {                                                     /* a canvas drawn on itself: from a copy */
        size_t n = (size_t)im->w * (size_t)im->h * 4;
        if (!(twin = malloc(n))) { c->error = "not enough memory"; return 0; }
        memcpy(twin, im->rgba, n); copy = *im; copy.rgba = twin; source = &copy;
      }
    }
    if (c->job->clip && c->size != (size_t)im->w * (size_t)im->h) c->error = "the clip does not fit the canvas";
    else { im->opaque = 0; c->error = paint_all(im, c->job, source); }
    free(twin);
  }
  return 0;
}
static int call(Call *c) { c->found = 0; c->error = NULL; int ran = moc_callback(moc_script_generation(), run, c, MOC_CB_CALLER, moc_lock_on_main() ? 2000 : -1); if (ran != 1 && !c->error) c->error = ran < 0 ? "the script is busy" : "the script is over"; return !c->error; }
NATIVE(n_size) {
  UNUSED;
  Call c = {.id = num(ctx, count, args, 0)};
  if (!call(&c)) return undefined(ctx);
  Val v[2] = {JSValueMakeNumber(ctx, c.w), JSValueMakeNumber(ctx, c.h)};
  return JSObjectMakeArray(ctx, 2, v, NULL);
}
static int whole(Ctx ctx, size_t count, const Val args[], size_t at, int n, int *v) {
  for (int i = 0; i < n; i++) { double d = num(ctx, count, args, at + (size_t)i); if (!(d >= -1e9 && d <= 1e9)) return 0; v[i] = (int)d; }
  return 1;
}
NATIVE(n_read) {
  UNUSED;
  Call c = {.id = num(ctx, count, args, 0), .kind = 1};
  c.bytes = view(ctx, count, args, 5, &c.size);
  if (!whole(ctx, count, args, 1, 4, c.v) || !c.bytes || c.v[2] < 1 || c.v[3] < 1 || (double)c.v[2] * c.v[3] * 4 > (double)c.size) return fail(ctx, exception, "bad arguments");
  return call(&c) ? undefined(ctx) : fail(ctx, exception, c.error);
}
NATIVE(n_write) {
  UNUSED;
  Call c = {.id = num(ctx, count, args, 0), .kind = 2};
  c.bytes = view(ctx, count, args, 1, &c.size);
  if (!whole(ctx, count, args, 2, 8, c.v) || !c.bytes || c.v[0] < 1 || c.v[1] < 1 || (double)c.v[0] * c.v[1] * 4 > (double)c.size || c.v[4] < 0 || c.v[5] < 0 || c.v[6] < 0 || c.v[7] < 0 ||
      (long)c.v[4] + c.v[6] > c.v[0] || (long)c.v[5] + c.v[7] > c.v[1]) return fail(ctx, exception, "bad arguments");
  return call(&c) ? undefined(ctx) : fail(ctx, exception, c.error);
}
static int job_of(Ctx ctx, size_t count, const Val args[], size_t at, int paint, Job *j) {
  size_t a, b, c = 0;
  j->path = view(ctx, count, args, at, &a); j->q = view(ctx, count, args, at + 1, &b);
  j->npath = a / 8; j->nq = b / 8;
  if (!j->q || j->nq < P_DASH || !(j->q[P_NDASH] >= 0) || P_DASH + j->q[P_NDASH] > (double)j->nq || (!j->path && a)) return 0;
  if (paint) { j->paint = view(ctx, count, args, at + 2, &c); j->npaint = c / 8; if (!j->paint || paint_need(j->paint, j->npaint) > j->npaint) return 0; }
  return 1;
}
NATIVE(n_draw) {
  UNUSED;
  Job j = {0};
  Call c = {.id = num(ctx, count, args, 0), .kind = 3, .job = &j};
  if (!job_of(ctx, count, args, 1, 1, &j)) return fail(ctx, exception, "bad arguments");
  j.clip = view(ctx, count, args, 4, &c.size);
  if (count > 5) {
    size_t n;
    j.mask = view(ctx, count, args, 5, &n);
    if (!j.mask || !whole(ctx, count, args, 6, 4, j.box) || j.box[2] < 1 || j.box[3] < 1 || (double)j.box[2] * j.box[3] > (double)n) return fail(ctx, exception, "bad arguments");
  }
  return call(&c) ? undefined(ctx) : fail(ctx, exception, c.error);
}
NATIVE(n_clip) {                                                             /* new = old (or everything) * coverage of the path */
  UNUSED;
  Job j = {0};
  int v[2];
  size_t n, m;
  unsigned char *old = view(ctx, count, args, 4, &m), *to = view(ctx, count, args, 5, &n);
  if (!whole(ctx, count, args, 0, 2, v) || !job_of(ctx, count, args, 2, 0, &j) || !to || v[0] < 1 || v[1] < 1 || n != (size_t)v[0] * (size_t)v[1] || (old && m != n)) return fail(ctx, exception, "bad arguments");
  Lines l;
  Cover c = {0};
  int good = shape(j.path, j.npath, j.q, j.nq, &l) && cover(&l, j.q[P_EVENODD] != 0, j.q[P_HARD] != 0, v[0], v[1], &c);
  lines_free(&l);
  if (!good) return fail(ctx, exception, "not enough memory");
  memset(to, 0, n);
  for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
    size_t at = (size_t)(c.y + y) * (size_t)v[0] + (size_t)(c.x + x);
    to[at] = (unsigned char)(c.a[(size_t)y * (size_t)c.w + (size_t)x] * (old ? old[at] : 255) / 255 + 0.5f);
  }
  free(c.a);
  return undefined(ctx);
}
NATIVE(n_hit) {
  UNUSED;
  Job j = {0};
  double x = num(ctx, count, args, 2), y = num(ctx, count, args, 3);
  Lines l;
  int winding = 0, on = 0;
  if (!job_of(ctx, count, args, 0, 0, &j)) return fail(ctx, exception, "bad arguments");
  if (!shape(j.path, j.npath, j.q, j.nq, &l)) { lines_free(&l); return fail(ctx, exception, "not enough memory"); }
  for (size_t i = 0; i < l.parts; i++) {
    const Pt *p = l.p + l.start[i];
    size_t n = part_size(&l, i);
    for (size_t k = 0; k < n; k++) {
      Pt a = p[k], b = p[k + 1 < n ? k + 1 : 0];
      double side_ = (b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x);
      if (fabs(side_) < 1e-9 && x >= fmin(a.x, b.x) && x <= fmax(a.x, b.x) && y >= fmin(a.y, b.y) && y <= fmax(a.y, b.y)) on = 1;
      if (a.y <= y && b.y > y && side_ > 0) winding++;
      if (b.y <= y && a.y > y && side_ < 0) winding--;
    }
  }
  lines_free(&l);
  return JSValueMakeBoolean(ctx, on || (j.q[P_EVENODD] != 0 ? winding & 1 : winding != 0));
}

/* ---------- text ---------- */
/* Core Text, asked by name as everywhere in the compat files: no framework header is needed, and on a PC the library is simply not there. */
typedef struct { double x, y; } CtPoint;
typedef struct { double x, y, w, h; } CtRect;
typedef struct { long at, n; } CtRange;
typedef struct { double a, b, c, d, x, y; } CtMatrix;
typedef const void *Ref;
typedef struct { Val *v; size_t n, room; Ctx ctx; double x0, y0, x1, y1; int bad; } Out;
static void out_add(Out *o, double d) {
  if (o->n == o->room) { size_t room = o->room ? o->room * 2 : 256; Val *v = realloc(o->v, room * sizeof *v); if (!v) { o->bad = 1; return; } o->v = v; o->room = room; }
  o->v[o->n++] = JSValueMakeNumber(o->ctx, d);
}
#define CT_FUNCTIONS(X) \
  X(Ref, CTFontCreateWithName, (Ref, double, const void *)) X(Ref, CTFontCreateCopyWithSymbolicTraits, (Ref, double, const void *, uint32_t, uint32_t)) X(Ref, CTFontCopyFamilyName, (Ref)) X(Ref, CTFontCopyPostScriptName, (Ref)) \
  X(Ref, CTLineCreateWithAttributedString, (Ref)) X(Ref, CTLineGetGlyphRuns, (Ref)) X(double, CTLineGetTypographicBounds, (Ref, double *, double *, double *)) X(long, CTRunGetGlyphCount, (Ref)) X(Ref, CTRunGetAttributes, (Ref)) \
  X(void, CTRunGetGlyphs, (Ref, CtRange, uint16_t *)) X(void, CTRunGetPositions, (Ref, CtRange, CtPoint *)) X(Ref, CTFontCreatePathForGlyph, (Ref, uint16_t, const void *)) X(double, CTFontGetAscent, (Ref)) X(double, CTFontGetDescent, (Ref)) \
  X(Ref, CFStringCreateWithCString, (Ref, const char *, uint32_t)) X(long, CFStringGetLength, (Ref)) X(long, CFStringCompare, (Ref, Ref, unsigned long)) X(Ref, CFArrayGetValueAtIndex, (Ref, long)) X(long, CFArrayGetCount, (Ref)) \
  X(Ref, CFDictionaryCreate, (Ref, const void **, const void **, long, const void *, const void *)) X(Ref, CFDictionaryGetValue, (Ref, Ref)) X(Ref, CFAttributedStringCreate, (Ref, Ref, Ref)) X(void, CFRelease, (Ref)) \
  X(uint32_t, CTFontGetSymbolicTraits, (Ref)) X(void, CTFontDrawGlyphs, (Ref, const uint16_t *, const CtPoint *, size_t, void *)) X(Ref, CGColorSpaceCreateDeviceRGB, (void)) X(void, CGContextConcatCTM, (void *, CtMatrix)) \
  X(void *, CGBitmapContextCreate, (void *, size_t, size_t, size_t, size_t, Ref, uint32_t)) X(_Bool, CGPathIsEmpty, (Ref)) X(CtRect, CGPathGetPathBoundingBox, (Ref))
/* (text, font name, size, bold, italic[, pixels, width, height, matrix]) -> [width, ascent, descent, left, right, top, bottom, number of coloured glyphs]; the origin is the start of the baseline. Glyphs that are pictures (emoji) are not in the masks of ffi_jspdf.c: with `pixels` (a Uint8Array, RGBA multiplied by alpha) they are drawn there through the matrix (6 numbers).
   undefined: Core Text is not there or gives nothing. */
#ifndef __APPLE__
extern void *moc_test_cg(const char *name) __attribute__((weak));
#endif
NATIVE(n_text) {
  UNUSED;
#define CT_VARIABLE(ret, name, params) static ret (*name) params;
  CT_FUNCTIONS(CT_VARIABLE)
  static int state;
  static Ref *key;
  static const void *keys, *values;
  if (!state) {
    void *lib = dlopen("/System/Library/Frameworks/CoreText.framework/CoreText", RTLD_LAZY);          /* its own dependencies (Core Foundation, Core Graphics) are found through it */
#ifdef __APPLE__
#define CT_FIND(name) (lib ? dlsym(lib, name) : NULL)
#else
#define CT_FIND(name) (moc_test_cg ? moc_test_cg(name) : NULL)          /* tests/jspdf_cg.h */
#endif
    state = 1; (void)lib;
#define CT_LOAD(ret, name, params) if (!(name = (ret (*) params)CT_FIND(#name))) state = -1;
    CT_FUNCTIONS(CT_LOAD)
    if (!(key = CT_FIND("kCTFontAttributeName")) || !(keys = CT_FIND("kCFTypeDictionaryKeyCallBacks")) || !(values = CT_FIND("kCFTypeDictionaryValueCallBacks"))) state = -1;
  }
  if (state < 0 || count < 5) return undefined(ctx);
  const uint32_t utf8 = 0x08000100;
  double size = num(ctx, count, args, 2);
  int bold = num(ctx, count, args, 3) != 0, italic = num(ctx, count, args, 4) != 0;
  char *part[2] = {NULL, NULL};
  for (int i = 0; i < 2; i++) {
    Str s = JSValueToStringCopy(ctx, args[i], NULL);
    size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
    if (n && (part[i] = malloc(n))) { part[i][0] = 0; JSStringGetUTF8CString(s, part[i], n); }
    if (s) JSStringRelease(s);
  }
  Ref font = NULL, text = part[0] ? CFStringCreateWithCString(NULL, part[0], utf8) : NULL;
  if (text && part[1] && size > 0) {
    Ref name = CFStringCreateWithCString(NULL, part[1], utf8), one = name ? CTFontCreateWithName(name, size, NULL) : NULL, family = one ? CTFontCopyFamilyName(one) : NULL, ps = one ? CTFontCopyPostScriptName(one) : NULL;
    if ((family && CFStringCompare(family, name, 1) == 0) || (ps && CFStringCompare(ps, name, 1) == 0)) font = one;          /* 1: letters of either case; Core Text answers another font for a name it does not know */
    else if (one) CFRelease(one);
    if (family) CFRelease(family);
    if (ps) CFRelease(ps);
    if (name) CFRelease(name);
    if (!font && (name = CFStringCreateWithCString(NULL, "Helvetica", utf8))) { font = CTFontCreateWithName(name, size, NULL); CFRelease(name); }
    uint32_t traits = (bold ? 2u : 0) | (italic ? 1u : 0);            /* kCTFontBoldTrait, kCTFontItalicTrait */
    Ref styled = font && traits ? CTFontCreateCopyWithSymbolicTraits(font, size, NULL, traits, traits) : NULL;
    if (styled) { CFRelease(font); font = styled; }
  }
  free(part[0]); free(part[1]);
  Out o = {.ctx = ctx, .x0 = 1e300, .y0 = 1e300, .x1 = -1e300, .y1 = -1e300};
  void *picture = NULL;
  size_t room = 0, W = (size_t)fmax(0, num(ctx, count, args, 6)), H = (size_t)fmax(0, num(ctx, count, args, 7));
  unsigned char *pixels = count >= 14 ? view(ctx, count, args, 5, &room) : NULL;
  if (font && pixels && W && H && W < 1u << 15 && H < 1u << 15 && room >= W * H * 4) {
    Ref space = CGColorSpaceCreateDeviceRGB();
    double m[6];
    for (size_t i = 0; i < 6; i++) m[i] = num(ctx, count, args, 8 + i);
    if (space) { picture = CGBitmapContextCreate(pixels, W, H, 8, W * 4, space, 1); CFRelease(space); }          /* 1: kCGImageAlphaPremultipliedLast */
    if (picture) CGContextConcatCTM(picture, (CtMatrix){m[0], -m[1], -m[2], m[3], m[4], (double)H - m[5]});          /* Core Graphics counts from the bottom */
  }
  double coloured = 0;
  if (font) {
    Ref attributes = CFDictionaryCreate(NULL, key, &font, 1, keys, values), string = attributes ? CFAttributedStringCreate(NULL, text, attributes) : NULL, line = string ? CTLineCreateWithAttributedString(string) : NULL;
    if (line) {
      out_add(&o, CTLineGetTypographicBounds(line, NULL, NULL, NULL)); out_add(&o, CTFontGetAscent(font)); out_add(&o, CTFontGetDescent(font));
      for (int i = 0; i < 5; i++) out_add(&o, 0);
      Ref runs = CTLineGetGlyphRuns(line);
      for (long r = 0; runs && r < CFArrayGetCount(runs); r++) {
        Ref run_ = CFArrayGetValueAtIndex(runs, r), used = CFDictionaryGetValue(CTRunGetAttributes(run_), *key);
        long n = CTRunGetGlyphCount(run_);
        uint16_t *g = malloc((size_t)n * sizeof *g + 1);
        CtPoint *at = malloc((size_t)n * sizeof *at + 1);
        if (g && at && used) {
          CtRange all = {0, 0};
          CTRunGetGlyphs(run_, all, g); CTRunGetPositions(run_, all, at);
          if (CTFontGetSymbolicTraits(used) & 1u << 13) { coloured += (double)n; if (picture) CTFontDrawGlyphs(used, g, at, (size_t)n, picture); }          /* kCTFontColorGlyphsTrait */
          else
          for (long i = 0; i < n; i++) {
            Ref path = CTFontCreatePathForGlyph(used, g[i], NULL);             /* none for a space */
            if (!path) continue;
            if (!CGPathIsEmpty(path)) {
              CtRect b = CGPathGetPathBoundingBox(path);
              o.x0 = fmin(o.x0, b.x + at[i].x); o.x1 = fmax(o.x1, b.x + b.w + at[i].x); o.y0 = fmin(o.y0, b.y + at[i].y); o.y1 = fmax(o.y1, b.y + b.h + at[i].y);
            }
            CFRelease(path);
          }
        }
        free(g); free(at);
      }
      if (o.n >= 8) o.v[7] = JSValueMakeNumber(ctx, coloured);
      if (o.x1 >= o.x0 && o.n >= 8) { double v[4] = {-o.x0, o.x1, o.y1, -o.y0}; for (int i = 0; i < 4; i++) o.v[3 + i] = JSValueMakeNumber(ctx, v[i]); }
      CFRelease(line);
    }
    if (string) CFRelease(string);
    if (attributes) CFRelease(attributes);
    CFRelease(font);
  }
  if (text) CFRelease(text);
  if (picture) CFRelease(picture);
  Val v = o.n && !o.bad ? JSObjectMakeArray(ctx, o.n, o.v, NULL) : undefined(ctx);
  free(o.v);
  return v;
}

/* (path[, 1: forget it]) -> the family name of the font file, made known to this process; undefined: no such file or no font; null: no Core Text */
NATIVE(n_font) {
  UNUSED;
  static const void *(*descriptors)(const void *), *(*attribute)(const void *, const void *), *(*file_url)(const void *, const unsigned char *, long, unsigned char), *(*item)(const void *, long);
  static _Bool (*add)(const void *, uint32_t, void *), (*forget)(const void *, uint32_t, void *);
  static long (*size)(const void *);
  static _Bool (*text)(const void *, char *, long, uint32_t);
  static void (*release)(const void *);
  static const void **family;
  static int state;
  if (!state) {
    void *lib = dlopen("/System/Library/Frameworks/CoreText.framework/CoreText", RTLD_LAZY);
    *(void **)&descriptors = lib ? dlsym(lib, "CTFontManagerCreateFontDescriptorsFromURL") : NULL; *(void **)&attribute = lib ? dlsym(lib, "CTFontDescriptorCopyAttribute") : NULL;
    *(void **)&add = lib ? dlsym(lib, "CTFontManagerRegisterFontsForURL") : NULL; *(void **)&forget = lib ? dlsym(lib, "CTFontManagerUnregisterFontsForURL") : NULL;
    *(void **)&file_url = lib ? dlsym(lib, "CFURLCreateFromFileSystemRepresentation") : NULL; *(void **)&item = lib ? dlsym(lib, "CFArrayGetValueAtIndex") : NULL; *(void **)&size = lib ? dlsym(lib, "CFArrayGetCount") : NULL;
    *(void **)&text = lib ? dlsym(lib, "CFStringGetCString") : NULL; *(void **)&release = lib ? dlsym(lib, "CFRelease") : NULL; family = lib ? dlsym(lib, "kCTFontFamilyNameAttribute") : NULL;
    state = descriptors && attribute && add && forget && file_url && item && size && text && release && family ? 1 : -1;
  }
  if (state < 0 || count < 1) return JSValueMakeNull(ctx);
  Str s = JSValueToStringCopy(ctx, args[0], NULL);
  size_t n = s ? JSStringGetMaximumUTF8CStringSize(s) : 0;
  char *path = n ? malloc(n) : NULL, name[512] = "";
  if (path) JSStringGetUTF8CString(s, path, n);
  if (s) JSStringRelease(s);
  const void *url = path && path[0] ? file_url(NULL, (const unsigned char *)path, (long)strlen(path), 0) : NULL;
  free(path);
  if (url && num(ctx, count, args, 1) != 0) forget(url, 1, NULL);
  else if (url) {
    const void *list = descriptors(url), *f = list && size(list) > 0 ? attribute(item(list, 0), *family) : NULL;
    if (f && !text(f, name, sizeof name, 0x08000100)) name[0] = 0;
    if (name[0]) add(url, 1, NULL);                                          /* 1: kCTFontManagerScopeProcess; a second time it fails, which does not matter */
    if (f) release(f);
    if (list) release(list);
  }
  if (url) release(url);
  if (!name[0]) return undefined(ctx);
  s = JSStringCreateWithUTF8CString(name);
  Val v = JSValueMakeString(ctx, s);
  JSStringRelease(s);
  return v;
}

void moc_jscanvas_host(Ctx ctx, Obj host) {
  static const struct { const char *name; CallFn fn; } fns[] = {{"size", n_size}, {"read", n_read}, {"write", n_write}, {"draw", n_draw}, {"clip", n_clip}, {"hit", n_hit}, {"text", n_text}, {"font", n_font}};
  Obj o = JSObjectMake(ctx, NULL, NULL);
  Str s = JSStringCreateWithUTF8CString("canvas");
  JSObjectSetProperty(ctx, host, s, o, 0, NULL);
  JSStringRelease(s);
  moc_jspdf_host(ctx, o);
  for (size_t i = 0; i < sizeof fns / sizeof *fns; i++) { s = JSStringCreateWithUTF8CString(fns[i].name); JSObjectSetProperty(ctx, o, s, JSObjectMakeFunctionWithCallback(ctx, s, fns[i].fn), 0, NULL); JSStringRelease(s); }
}
