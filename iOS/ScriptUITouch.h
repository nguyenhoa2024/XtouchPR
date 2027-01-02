/* Which report of a finger counts in the helper process for windows. A finger on one of its windows can be reported three times: by UIKit itself (native), by an event the system sends to this
   process because the window is under the finger (direct), and by the listener for all input of the device (seen), which also hears what other applications get. Not every iOS does the first
   two for a process like this one. The first touch tells: it waits a moment for a better report, and from then on one source is used. Pure logic, tested on Linux (tests/uitouch.c). */
#ifndef MOC_SCRIPT_UI_TOUCH_H
#define MOC_SCRIPT_UI_TOUCH_H
#include <math.h>
#include <string.h>
typedef struct { int phase, finger; double x, y; } MocUiPoint;              /* phase 0 down, 1 move, 2 up; points of the upright screen */
enum { UT_UNKNOWN, UT_SEEN, UT_DIRECT, UT_NATIVE };
/* How direct events give a place: not known yet, parts of the screen (0…1), points, pixels, points inside the window. */
enum { UT_NO_SPACE, UT_PART, UT_POINTS, UT_PIXELS, UT_LOCAL };
#define UT_WAIT 0.06                                                        /* seconds the first touch waits */
enum { UT_HELD = 48 };
typedef struct {
    int mode, space, down, better;                                          /* down: fingers followed in UT_SEEN; better: direct events came although the mode is UT_SEEN */
    double w, h, scale, since;                                              /* screen in points */
    MocUiPoint held[UT_HELD]; int count;
    int seen, direct, native;                                               /* numbers of events, for the log */
    int missed;                                                             /* fingers that came down since UIKit delivered one */
} MocUiTouches;

static inline void ut_convert(const MocUiTouches *t, int space, MocUiPoint p, double ox, double oy, MocUiPoint *out){
    *out = p;
    if(space == UT_PART){ out->x *= t->w; out->y *= t->h; } else if(space == UT_PIXELS){ out->x /= t->scale; out->y /= t->scale; } else if(space == UT_LOCAL){ out->x += ox; out->y += oy; }
}
/* An event of the listener. `inside`: a finger comes down on one of our windows. Number of points to deliver: 0 or 1. */
static inline int ut_seen(MocUiTouches *t, MocUiPoint p, int inside, double now, MocUiPoint *out){
    t->seen++;
    if(t->mode == UT_SEEN){
        if(p.phase == 0 && inside) t->down++;
        if(p.phase == 2 && t->down > 0) t->down--;
        if(!t->down && t->better) t->mode = UT_DIRECT;                      /* from the next touch on */
        *out = p; return 1;
    }
    if(t->mode == UT_UNKNOWN || (t->mode == UT_DIRECT && t->space == UT_NO_SPACE)){
        int known = 0; for(int i = 0; i < t->count; i++) known |= t->held[i].finger == p.finger;
        if(p.phase == 0 ? inside : known){ if(!t->count) t->since = now; if(t->count == UT_HELD) t->count--; t->held[t->count++] = p; }
    }
    return 0;
}
/* An event the system sent to this process; ox, oy: corner of the window it is for. */
static inline int ut_direct(MocUiTouches *t, MocUiPoint p, double ox, double oy, MocUiPoint *out){
    t->direct++;
    if(t->mode == UT_NATIVE){                                               /* three fingers in a row it did not deliver: it was an exception */
        if(p.phase == 0 && ++t->missed > 2) t->mode = UT_DIRECT; else return 0;
    }
    if(t->mode == UT_SEEN){ t->better = 1; if(!t->down) t->mode = UT_DIRECT; else return 0; }
    t->mode = UT_DIRECT;
    int space = t->space;
    if(space == UT_NO_SPACE){                                               /* the listener has reported the same finger at a place that is certain */
        double best = 4;
        for(int i = t->count - 1; i >= 0; i--){
            if(t->held[i].phase != p.phase) continue;
            for(int k = UT_PART; k <= UT_LOCAL; k++){ MocUiPoint q; ut_convert(t, k, p, ox, oy, &q); double d = hypot(q.x - t->held[i].x, q.y - t->held[i].y); if(d < best - 0.01){ best = d; space = k; } }
            break;
        }
        if(space != UT_NO_SPACE){ t->space = space; t->count = 0; }
        else space = p.x >= 0 && p.x <= 1 && p.y >= 0 && p.y <= 1 ? UT_PART : UT_POINTS;        /* a guess, asked again with the next event */
    }
    ut_convert(t, space, p, ox, oy, out);
    return 1;
}
static inline void ut_native(MocUiTouches *t){ t->native++; t->missed = 0; t->mode = UT_NATIVE; t->count = 0; }
/* UT_WAIT after the first finger came down: nothing better was heard, so everything held is delivered. */
static inline int ut_late(MocUiTouches *t, double now, MocUiPoint out[UT_HELD]){
    if(t->mode != UT_UNKNOWN || !t->count || now - t->since < UT_WAIT - 0.005) return 0;
    int n = t->count; memcpy(out, t->held, (size_t)n * sizeof *out);
    t->mode = UT_SEEN; t->count = 0;
    for(int i = 0; i < n; i++){ if(out[i].phase == 0) t->down++; else if(out[i].phase == 2 && t->down > 0) t->down--; }
    return n;
}
/* The same finger in both reports. The system tells this process that a finger came down on its window, but then drops most of the moves and often the end (measured: 14 of 200 events of a swipe of 0.3 s), so
   a page scrolled half the way and never glided on. The listener hears everything: once both reports of a finger are known to belong together, the listener leads it and the system's moves are dropped. */
#define UT_NEAR 6.0                                                         /* points between the two places where a finger came down */
enum { UT_PAIRS = 12, UT_DROP = 0, UT_DELIVER = 1, UT_CHECK = 2 };
typedef struct { int used, heard, direct, lifted; double x0, y0, x, y; } MocUiPair;       /* heard, direct: number of the finger there, -1 = not reported there */
typedef struct { MocUiPair pair[UT_PAIRS]; } MocUiPairs;
static inline MocUiPair *ut_pair(MocUiPairs *t, int direct, int finger){
    for(int i = 0; i < UT_PAIRS; i++) if(t->pair[i].used && (direct ? t->pair[i].direct : t->pair[i].heard) == finger) return &t->pair[i];
    return NULL;
}
static inline MocUiPair *ut_partner(MocUiPairs *t, int direct, MocUiPoint p){      /* a finger only the other side has reported, down at the same place */
    MocUiPair *best = NULL; double least = UT_NEAR;
    for(int i = 0; i < UT_PAIRS; i++){ MocUiPair *q = &t->pair[i]; if(!q->used || (direct ? q->direct : q->heard) >= 0) continue; double d = hypot(q->x0 - p.x, q->y0 - p.y); if(d <= least){ least = d; best = q; } }
    return best;
}
static inline void ut_add(MocUiPairs *t, int direct, MocUiPoint p){
    MocUiPair *q = NULL; for(int i = 0; i < UT_PAIRS && !q; i++) if(!t->pair[i].used) q = &t->pair[i];
    for(int i = 0; i < UT_PAIRS && !q; i++) if(t->pair[i].lifted) q = &t->pair[i];
    if(q) *q = (MocUiPair){1, direct ? -1 : p.finger, direct ? p.finger : -1, 0, p.x, p.y, p.x, p.y};
}
/* An event of the listener, in points. 1: deliver *out, which carries the number the system gave the finger. */
static inline int ut_hear(MocUiPairs *t, MocUiPoint p, int inside, MocUiPoint *out){
    MocUiPair *q = ut_pair(t, 0, p.finger);
    if(p.phase == 0){
        if(q) q->used = 0;                                                  /* an old one whose end nobody waited for */
        if(!inside) return 0;
        if((q = ut_partner(t, 0, p))) q->heard = p.finger; else ut_add(t, 0, p);
        return 0;
    }
    if(!q || q->lifted) return 0;
    q->x = p.x; q->y = p.y;
    if(q->direct < 0){ if(p.phase == 2) q->lifted = 1; return 0; }          /* the system has not said anything yet */
    *out = p; out->finger = q->direct;
    if(p.phase == 2) q->used = 0;
    return 1;
}
/* An event of the system, in points. UT_CHECK: the finger is up; should the listener have missed that, ut_left() says so a moment later. */
static inline int ut_take(MocUiPairs *t, MocUiPoint p){
    MocUiPair *q = ut_pair(t, 1, p.finger);
    if(p.phase == 0){
        if(q) q->used = 0;
        q = ut_partner(t, 1, p);
        if(!q) ut_add(t, 1, p); else if(q->lifted) q->used = 0; else q->direct = p.finger;
        return UT_DELIVER;
    }
    if(!q) return UT_DELIVER;
    if(q->heard < 0){ if(p.phase == 2) q->used = 0; return UT_DELIVER; }
    return p.phase == 2 ? UT_CHECK : UT_DROP;
}
/* 1: the listener still leads this finger. It is forgotten. */
static inline int ut_left(MocUiPairs *t, int finger){ MocUiPair *q = ut_pair(t, 1, finger); if(!q) return 0; q->used = 0; return 1; }
/* The listener is only needed until the source and its places are known. */
static inline int ut_listening(const MocUiTouches *t){ return !(t->mode == UT_NATIVE || (t->mode == UT_DIRECT && t->space != UT_NO_SPACE)); }
#endif
