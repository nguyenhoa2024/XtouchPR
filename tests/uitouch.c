/* iOS/ScriptUITouch.h: one source per finger, no touch twice, places in every unit. cc -std=c11 -I iOS tests/uitouch.c -lm */
#include "ScriptUITouch.h"
#include <stdio.h>
static int bad;
#define CHECK(c) do { if(!(c)){ bad++; printf("FAIL line %d: %s\n", __LINE__, #c); } } while(0)
static MocUiTouches fresh(void){ MocUiTouches t; memset(&t, 0, sizeof t); t.w = 375; t.h = 667; t.scale = 2; return t; }
static MocUiPoint pt(int phase, double x, double y){ MocUiPoint p = {phase, 1, x, y}; return p; }
int main(void){
    MocUiPoint o[UT_HELD]; MocUiTouches t;
    /* only the listener hears: held for a moment, then everything in order, later touches at once */
    t = fresh(); CHECK(ut_listening(&t) && !ut_seen(&t, pt(0, 50, 60), 1, 10, o) && !ut_seen(&t, pt(1, 51, 60), 1, 10.02, o)); CHECK(!ut_late(&t, 10.03, o));
    CHECK(ut_late(&t, 10.06, o) == 2 && o[0].phase == 0 && o[1].x == 51); CHECK(t.mode == UT_SEEN && !ut_late(&t, 11, o));
    CHECK(ut_seen(&t, pt(2, 51, 60), 1, 10.1, o) == 1 && t.down == 0); CHECK(ut_seen(&t, pt(0, 5, 6), 1, 12, o) == 1 && ut_listening(&t));
    /* direct events turn up after all: from the next touch on they are used, this one is not delivered twice */
    CHECK(ut_direct(&t, pt(0, 5, 6), 0, 0, o) == 0 && t.mode == UT_SEEN); CHECK(ut_seen(&t, pt(2, 5, 6), 1, 12.1, o) == 1 && t.mode == UT_DIRECT); CHECK(ut_seen(&t, pt(0, 9, 9), 1, 13, o) == 0);
    CHECK(ut_direct(&t, pt(0, 9, 9), 0, 0, o) == 1);
    /* a finger beside our windows is nobody's */
    t = fresh(); CHECK(!ut_seen(&t, pt(0, 50, 60), 0, 1, o) && !ut_seen(&t, pt(2, 50, 60), 0, 1.1, o) && !ut_late(&t, 2, o) && t.mode == UT_UNKNOWN);
    /* direct events in every unit, for a window at 100, 300 */
    const double raw[][2] = {{120 / 375., 340 / 667.}, {120, 340}, {240, 680}, {20, 40}}; const int space[] = {UT_PART, UT_POINTS, UT_PIXELS, UT_LOCAL};
    for(int i = 0; i < 4; i++){
        t = fresh(); ut_seen(&t, pt(0, 120, 340), 1, 1, o);
        CHECK(ut_direct(&t, pt(0, raw[i][0], raw[i][1]), 100, 300, o) == 1 && fabs(o[0].x - 120) < 1e-6 && fabs(o[0].y - 340) < 1e-6 && t.space == space[i] && !ut_listening(&t));
        CHECK(ut_direct(&t, pt(2, raw[i][0], raw[i][1]), 100, 300, o) == 1 && fabs(o[0].y - 340) < 1e-6 && !ut_late(&t, 9, o));
    }
    /* direct first, listener second: a guess for the first event, certain from the next */
    t = fresh(); CHECK(ut_direct(&t, pt(0, .5, .5), 0, 0, o) == 1 && fabs(o[0].x - 187.5) < 1e-9 && t.space == UT_NO_SPACE); ut_seen(&t, pt(0, 187.5, 333.5), 1, 1, o); ut_seen(&t, pt(1, 190, 333.5), 1, 1, o);
    CHECK(ut_direct(&t, pt(1, 190 / 375., .5), 0, 0, o) == 1 && t.space == UT_PART); CHECK(!ut_late(&t, 9, o));
    /* UIKit does it itself */
    t = fresh(); ut_seen(&t, pt(0, 1, 2), 1, 1, o); ut_native(&t); CHECK(!ut_late(&t, 9, o) && !ut_direct(&t, pt(0, 1, 2), 0, 0, o) && !ut_seen(&t, pt(0, 1, 2), 1, 1, o) && !ut_listening(&t));
    for(int i = 0; i < 5; i++){ CHECK(!ut_direct(&t, pt(0, 9, 9), 0, 0, o) && !ut_direct(&t, pt(2, 9, 9), 0, 0, o)); ut_native(&t); }
    CHECK(!ut_direct(&t, pt(0, 9, 9), 0, 0, o) && !ut_direct(&t, pt(0, 9, 9), 0, 0, o) && ut_direct(&t, pt(0, 9, 9), 0, 0, o) == 1 && t.mode == UT_DIRECT && ut_listening(&t));      /* no longer */
    /* a very long first drag does not run over */
    t = fresh(); ut_seen(&t, pt(0, 1, 2), 1, 1, o); for(int i = 0; i < 200; i++) ut_seen(&t, pt(1, i, 2), 1, 1, o);
    CHECK(ut_late(&t, 2, o) == UT_HELD);
    puts(bad ? "UI TOUCH FAILED" : "UI TOUCH OK"); return bad != 0;
}
