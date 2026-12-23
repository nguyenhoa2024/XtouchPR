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
/* The listener is only needed until the source and its places are known. */
static inline int ut_listening(const MocUiTouches *t){ return !(t->mode == UT_NATIVE || (t->mode == UT_DIRECT && t->space != UT_NO_SPACE)); }
#endif
