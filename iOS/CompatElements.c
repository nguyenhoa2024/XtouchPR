/* CompatElements.c: what applications say about their controls, through AXRuntime (needs the entitlement com.apple.accessibility.api). See CompatInput.h.
   Measured on iOS 15.8.8: the list of an application is one question and brings most properties of every element along; a second question per element (2 to 4 ms) fetches the rest at once.
   AXRuntime never gets a question about our own process: it would run our accessibility code in place, and stops the process when that happens off the main thread. Our own windows are read
   with UIKit (OwnElements in CompatInput.swift). "What is at this point of the screen" is asked on the main thread, where nothing of ours can come to the front between the check and the question. */
#include "CompatInput.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && TARGET_OS_IOS
#include <dispatch/dispatch.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <limits.h>
#include <math.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

extern int moc_host_screen_size(double *w, double *h);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);
/* CoreFoundation, declared here because its headers are part of the iOS SDK only. */
extern const void *CFRetain(const void *o);
extern void CFRelease(const void *o);
extern unsigned long CFGetTypeID(const void *o);
extern unsigned char CFEqual(const void *a, const void *b);
typedef struct { double x, y; } Point;
typedef struct { double x, y, w, h; } Rect;
typedef struct { long location, length; } Range;

#define SEND(type, ...) ((type(*)(id, SEL, ##__VA_ARGS__))objc_msgSend)
static int answers(id o, const char *name){ return o && class_respondsToSelector(object_getClass(o), sel_registerName(name)); }
static id ask(id o, const char *name){ return answers(o,name) ? SEND(id)(o, sel_registerName(name)) : NULL; }
static id kind(const char *name){ return (id)objc_getClass(name); }
static unsigned long count_of(id list){ return answers(list,"count") ? SEND(unsigned long)(list, sel_registerName("count")) : 0; }
static id item(id list, unsigned long i){ return SEND(id, unsigned long)(list, sel_registerName("objectAtIndex:"), i); }

/* ---------- AXRuntime ---------- */
enum { TIMEOUT = 2, E_GONE = -25202 /* no such element (any more) */, E_OURS = 1 /* not asked: something of ours is on the screen */, E_BUSY = 2 /* our main thread did not get to it in time */ };
/* Properties a list does not bring along, in the order of the question. */
enum { SELECTION, CONTAINER, VISIBLE, SPOKEN, DISPLAY, AREAS, INPUTS, BUNDLE, ASKED };
static const int NUMBER[ASKED] = {2005, 2012, 2025, 2085, 2123, 2145, 2186, 3003};
static struct {
    void *(*app)(int); void *(*all)(void); int (*hit)(void *, float, float, void **); int (*timeout)(void *, float); int (*pid)(void *, int *); int (*error)(void);
    unsigned long (*box_kind)(void); int (*box_type)(const void *); unsigned char (*unbox)(const void *, int, void *);
    id Element, question, brief; void *system; const char *missing;                             /* brief: the question without VISIBLE, the slow one of them (3 to 4 ms of the 5 for an element) */
} ax;
static void find(void **to, const char *name){ *to = dlsym(RTLD_DEFAULT, name); if(!*to && !ax.missing) ax.missing = name; }
static void load(void){
    void *pool = objc_autoreleasePoolPush();
    if(!dlopen("/System/Library/PrivateFrameworks/AXRuntime.framework/AXRuntime", RTLD_LAZY)) ax.missing = "AXRuntime.framework";
    find((void**)&ax.app, "_AXUIElementCreateAppElementWithPid"); find((void**)&ax.all, "AXUIElementCreateSystemWide"); find((void**)&ax.hit, "AXUIElementCopyElementAtPosition");
    find((void**)&ax.timeout, "AXUIElementSetMessagingTimeout"); find((void**)&ax.pid, "AXUIElementGetPid"); find((void**)&ax.error, "AXUIElementLastGlobalError");
    find((void**)&ax.box_kind, "AXValueGetTypeID"); find((void**)&ax.box_type, "AXValueGetType"); find((void**)&ax.unbox, "AXValueGetValue");
    ax.Element = kind("AXElement");
    if(!ax.missing && !answers(ax.Element,"elementWithAXUIElement:")) ax.missing = "AXElement";
    if(!ax.missing){
        id list = ask(ask(kind("NSMutableArray"),"alloc"),"init"), brief = ask(ask(kind("NSMutableArray"),"alloc"),"init");      /* kept for good */
        for(int i = 0; i < ASKED; i++){ id n = SEND(id, int)(kind("NSNumber"), sel_registerName("numberWithInt:"), NUMBER[i]); SEND(void, id)(list, sel_registerName("addObject:"), n); if(i != VISIBLE) SEND(void, id)(brief, sel_registerName("addObject:"), n); }
        ax.question = list; ax.brief = brief; ax.system = ax.all();
        if(ax.system) ax.timeout(ax.system, TIMEOUT); else ax.missing = "AXUIElementCreateSystemWide";
    }
    objc_autoreleasePoolPop(pool);
}
static int ready(void){ static pthread_once_t once = PTHREAD_ONCE_INIT; pthread_once(&once, load); return !ax.missing; }
static id element_of(void *ref){ return ref ? SEND(id, void*)(ax.Element, sel_registerName("elementWithAXUIElement:"), ref) : NULL; }
static void *ref_of(id e){ return answers(e,"elementRef") ? SEND(void*)(e, sel_registerName("elementRef")) : NULL; }
static int pid_of(void *ref){ int pid = 0; return ref && !ax.pid(ref, &pid) ? pid : 0; }
/* Structures arrive in a box; type 5 is an error code instead of a value. */
static int unboxed(id v, int type, void *out){ return v && !strcmp(object_getClassName(v),"__NSCFType") && CFGetTypeID(v) == ax.box_kind() && ax.box_type(v) == type && ax.unbox(v, type, out); }

/* ---------- JSON ---------- */
typedef struct { char *s; size_t n, cap; int failed; } Text;
static void add(Text *t, const char *s, size_t n){
    if(t->failed) return;
    if(t->n + n + 1 > t->cap){
        size_t cap = t->cap ? t->cap * 2 : 16384; while(cap < t->n + n + 1) cap *= 2;
        char *p = realloc(t->s, cap); if(!p){ t->failed = 1; return; }
        t->s = p; t->cap = cap;
    }
    memcpy(t->s + t->n, s, n); t->n += n; t->s[t->n] = 0;
}
static void word(Text *t, const char *s){ add(t, s, strlen(s)); }
static void quoted(Text *t, const char *s){
    add(t, "\"", 1);
    for(const char *p = s; *p; p++){
        unsigned char c = (unsigned char)*p; char b[8];
        if(c == '"' || c == '\\'){ b[0] = '\\'; b[1] = (char)c; add(t, b, 2); } else if(c < 32){ snprintf(b, sizeof b, "\\u%04x", c); word(t, b); } else add(t, p, 1);
    }
    add(t, "\"", 1);
}
static void name(Text *t, const char *key){ if(t->n && t->s[t->n - 1] != '{') add(t, ",", 1); quoted(t, key); add(t, ":", 1); }
static void number(Text *t, const char *key, double v){ char b[40]; snprintf(b, sizeof b, v == floor(v) && fabs(v) < 1e15 ? "%.0f" : "%.3f", v); name(t, key); word(t, isfinite(v) ? b : "0"); }
static void truth(Text *t, const char *key, int on){ name(t, key); word(t, on ? "true" : "false"); }
static void place(Text *t, const char *key, Point p){ name(t, key); add(t, "{", 1); number(t, "x", p.x); number(t, "y", p.y); add(t, "}", 1); }
static const char *utf8(id v){
    if(!answers(v,"UTF8String")) v = answers(v,"stringValue") ? ask(v,"stringValue") : NULL;
    return answers(v,"UTF8String") ? SEND(const char*)(v, sel_registerName("UTF8String")) : NULL;
}
static void words(Text *t, const char *key, id v){ const char *s = utf8(v); if(s && *s){ name(t, key); quoted(t, s); } }

/* ---------- one element ---------- */
/* Bits: the constants kAX...Trait of AXRuntime on iOS 15.8 (read on a phone 2026-12-26); bit 34 is not among them, the original calls it Spacer. Order: as the original names them, as far as it
   was seen (all but the last of the first group before Scrollable; then Button, Selected, TabButton, BackButton, Toggle, TextOperationsAvailable; Adjustable, UpdatesFrequently, StatusBarElement); the rest by bit. */
static const struct { unsigned long long bit; const char *name; } TRAITS[] = {
    {1ULL<<1,"Link"},{1ULL<<2,"Image"},{1ULL<<4,"PlaysSound"},{1ULL<<5,"KeyboardKey"},{1ULL<<6,"StaticText"},{1ULL<<7,"SummaryElement"},{1ULL<<8,"NotEnabled"},
    {1ULL<<10,"SearchField"},{1ULL<<11,"StartsMediaSession"},{1ULL<<13,"AllowsDirectInteraction"},{1ULL<<14,"CausesPageTurn"},{1ULL<<15,"TabBar"},{1ULL<<16,"Header"},{1ULL<<17,"WebContent"},
    {1ULL<<18,"TextEntry"},{1ULL<<19,"PickerElement"},{1ULL<<20,"RadioButton"},{1ULL<<21,"IsEditing"},{1ULL<<22,"LaunchIcon"},{1ULL<<34,"Spacer"},{1ULL<<58,"AllowsLayoutChangeInStatusBar"},
    {1ULL<<33,"Scrollable"},{1ULL,"Button"},{1ULL<<3,"Selected"},{1ULL<<28,"TabButton"},{1ULL<<27,"BackButton"},{1ULL<<53,"Toggle"},{1ULL<<37,"TextOperationsAvailable"},
    {1ULL<<12,"Adjustable"},{1ULL<<9,"UpdatesFrequently"},{1ULL<<23,"StatusBarElement"},
    {1ULL<<24,"SecureTextField"},{1ULL<<25,"Inactive"},{1ULL<<26,"Footer"},{1ULL<<29,"AutoCorrectCandidate"},{1ULL<<30,"DeleteKey"},{1ULL<<31,"SelectionDismissesItem"},{1ULL<<32,"Visited"},
    {1ULL<<35,"TableIndex"},{1ULL<<36,"Map"},{1ULL<<38,"Draggable"},{1ULL<<39,"GesturePracticeRegion"},{1ULL<<40,"PopupButton"},{1ULL<<41,"AllowsNativeSliding"},{1ULL<<42,"MathEquation"},
    {1ULL<<43,"ContainedByTable"},{1ULL<<44,"ContainedByList"},{1ULL<<45,"TouchContainer"},{1ULL<<46,"SupportsZoom"},{1ULL<<47,"TextArea"},{1ULL<<48,"BookContent"},{1ULL<<49,"ContainedByLandmark"},
    {1ULL<<50,"FolderIcon"},{1ULL<<52,"MenuItem"},{1ULL<<54,"IgnoreItemChooser"},{1ULL<<55,"SupportsTrackingDetail"},{1ULL<<56,"Alert"},{1ULL<<59,"WebInteractiveVideo"}};
enum { MOST = 5000 };                                                                           /* elements in one answer, children included */
typedef struct { void **p; int n, cap; } Set;                                                   /* elements, retained */
typedef struct {
    Text out; const MocElementQuery *q; int left, shown, hung;
    double w, h;                                                                                /* screen in points */
    struct { id container, areas; unsigned long long traits; int map; } known[16]; int nknown, oldest;      /* elements of one container with the same kinds of areas and traits are asked once whether they lie on a map: isMap looks at nothing else */
    Set seen, tried;                                                                            /* elements of the top level; elements whose centre was tried */
    int blind;                                                                                  /* the main thread is busy: no further centre is tried in this answer */
    int late;                                                                                   /* a further list took too long: the answer has the first list and what came before */
    Set inside; int collect;                                                                    /* while an element of the grid is written: everything below it */
    int found, covers, skipped, again;                                                          /* what the grid met: new elements, areas, points inside an area, elements known already */
    unsigned char *gone;                                                                        /* by place in `seen`: left out, an element of the grid has it below itself */
} Walk;
static int stopped(const Walk *w){ return w->hung || (w->q->stop && w->q->stop(w->q->ctx)); }
static double seconds(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
const char *moc_input_trait(int i, unsigned long long *bit){ if(i < 0 || i >= (int)(sizeof TRAITS / sizeof *TRAITS)) return NULL; *bit = TRAITS[i].bit; return TRAITS[i].name; }
/* 1 = new. SpringBoard names the elements of widgets twice. */
static int fresh(Set *w, void *ref){
    if(!ref) return 1;
    for(int i = 0; i < w->n; i++) if(CFEqual(w->p[i], ref)) return 0;
    if(w->n == w->cap){ int cap = w->cap ? w->cap * 2 : 64; void **p = realloc(w->p, (size_t)cap * sizeof *p); if(!p) return 1; w->p = p; w->cap = cap; }
    CFRetain(ref); w->p[w->n++] = ref;
    return 1;
}
static void set_free(Set *w){ for(int i = 0; i < w->n; i++) CFRelease(w->p[i]); free(w->p); w->p = NULL; w->n = w->cap = 0; }
static int same(id a, id b){ return a == b || (a && b && SEND(signed char, id)(a, sel_registerName("isEqual:"), b)); }
static void drop(id o){ if(o) SEND(void)(o, sel_registerName("release")); }
static id hold(id o){ return o ? SEND(id)(o, sel_registerName("retain")) : NULL; }
static int on_map(Walk *w, id e, unsigned long long traits, id container, id areas){
    if(!count_of(areas)) areas = NULL;                                                          /* no list, an empty one or an error code: none */
    const int real = answers(container,"isEqual:") && (!areas || answers(areas,"isEqual:"));
    for(int i = 0; real && i < w->nknown; i++) if(w->known[i].traits == traits && same(w->known[i].container, container) && same(w->known[i].areas, areas)) return w->known[i].map;
    int map = answers(e,"isMap") && SEND(_Bool)(e, sel_registerName("isMap"));
    if(real){
        const int most = sizeof w->known / sizeof *w->known; int i = w->nknown < most ? w->nknown++ : w->oldest++ % most;
        drop(w->known[i].container); drop(w->known[i].areas); w->known[i].container = hold(container); w->known[i].areas = hold(areas); w->known[i].traits = traits; w->known[i].map = map;
    }
    return map;
}
static void known_free(Walk *w){ for(int i = 0; i < w->nknown; i++){ drop(w->known[i].container); drop(w->known[i].areas); } w->nknown = 0; }
static void *hit_anything(const MocElementQuery *q, double x, double y, int *code);
static void element(Walk *w, id e, int depth){
    Text *t = &w->out; const MocElementQuery *q = w->q; id v[ASKED] = {0};
    void *pool = objc_autoreleasePoolPush();
    w->left--;
    double start = seconds(); const int brief = q->no_visible && !q->hits;
    id ui = ask(e,"uiElement"), values = answers(ui,"valueArrayWithAXAttributes:") ? SEND(id, id)(ui, sel_registerName("valueArrayWithAXAttributes:"), brief ? ax.brief : ax.question) : NULL;
    if(!values && seconds() - start > 1) w->hung = 1;                                           /* it answered the list and stopped answering: do not wait for every element */
    if(count_of(values) == (unsigned long)(ASKED - brief)) for(int i = 0, k = 0; i < ASKED; i++) if(!brief || i != VISIBLE) v[i] = item(values, (unsigned long)k++);
    unsigned long long traits = answers(e,"traits") ? SEND(unsigned long long)(e, sel_registerName("traits")) : 0;
    id label = ask(e,"label");
    /* The home screen lists an element of another process that answers nothing: every question to it takes 15 to 20 ms, and there were about eight. Three empty answers in a row, and the rest is not asked:
       it is reported with the same zeros as before, and as the original reports it. */
    const int mute = values && !count_of(values) && !traits && !label && q->pid && pid_of(ref_of(e)) != q->pid;
    add(t, "{", 1);
    words(t, "text", label); if(!mute){ const char *val = utf8(ask(e,"value")); if(val){ name(t, "value"); quoted(t, val); } }    /* an empty value is a value (cells of a list in the original) */ if(!mute){ words(t, "identifier", ask(e,"identifier")); words(t, "hint", ask(e,"hint")); } words(t, "bundleId", v[BUNDLE]); { const char *say = utf8(v[SPOKEN]); if(say){ name(t, "speakThisString"); quoted(t, say); } }
    unsigned long inputs = count_of(v[INPUTS]);
    if(answers(v[INPUTS],"objectAtIndex:")){                                                    /* an empty list is an answer too */
        int some = 0; if(inputs) words(t, "speechInputLabel", item(v[INPUTS], 0)); name(t, "userInputLabels"); add(t, "[", 1);
        for(unsigned long i = 0; i < inputs; i++){ const char *s = utf8(item(v[INPUTS], i)); if(s){ if(some++) add(t, ",", 1); quoted(t, s); } }
        add(t, "]", 1);
    }
    Point c = {0, 0};
    if(answers(e,"frame")){
        Rect r = {0, 0, 0, 0}; if(!mute) r = SEND(Rect)(e, sel_registerName("frame"));
        number(t, "x", round(r.x * q->scale)); number(t, "y", round(r.y * q->scale)); number(t, "width", round(r.w * q->scale)); number(t, "height", round(r.h * q->scale));
        c.x = r.x + r.w / 2; c.y = r.y + r.h / 2;
        if(!mute && answers(e,"centerPoint")){ Point p = SEND(Point)(e, sel_registerName("centerPoint")); if(isfinite(p.x) && isfinite(p.y) && (p.x != 0 || p.y != 0)) c = p; }
        Point pixel = {c.x * q->scale, c.y * q->scale}; place(t, "centerPoint", pixel);
    }
    char b[24]; int some = 0; snprintf(b, sizeof b, "%lld", (long long)traits); name(t, "traits"); word(t, b); name(t, "traitsDescription"); add(t, "[", 1);
    for(size_t i = 0; i < sizeof TRAITS / sizeof *TRAITS; i++) if(traits & TRAITS[i].bit){ if(some++) add(t, ",", 1); quoted(t, TRAITS[i].name); }
    add(t, "]", 1);
    static const char *const FLAGS[] = {"hasTextEntry","hasWebContent","isMathEquation","isKeyboardKey","isAccessibleElement","isComboBox"};
    for(size_t i = 0; i < sizeof FLAGS / sizeof *FLAGS; i++) if(answers(e,FLAGS[i])) truth(t, FLAGS[i], !mute && SEND(_Bool)(e, sel_registerName(FLAGS[i])));
    if(!q->no_visible && answers(v[VISIBLE],"boolValue")) truth(t, "isVisible", SEND(_Bool)(v[VISIBLE], sel_registerName("boolValue")));
    if(!q->no_map) truth(t, "isMap", !mute && on_map(w, e, traits, v[CONTAINER], v[AREAS]));
    if(answers(e,"windowContextId")) number(t, "windowContextId", mute ? 0 : SEND(unsigned)(e, sel_registerName("windowContextId")));
    if(answers(v[DISPLAY],"unsignedIntValue")) number(t, "windowDisplayId", SEND(unsigned)(v[DISPLAY], sel_registerName("unsignedIntValue")));
    Range r = {0, 0};
    if(unboxed(v[SELECTION], 4, &r)){
        name(t, "selectedTextRange"); add(t, "{", 1); number(t, "location", r.location < 0 || r.location > INT_MAX ? INT_MAX : (double)r.location); number(t, "length", r.length < 0 || r.length > INT_MAX ? 0 : (double)r.length); add(t, "}", 1);
    }
    if(q->hits){                                                                                /* is it what a finger on its centre would meet? */
        int inside = c.x >= 0 && c.y >= 0 && c.x < w->w && c.y < w->h, code = 0; void *top = inside && !w->blind ? hit_anything(q, c.x, c.y, &code) : NULL, *me = ref_of(e);
        if(code == E_BUSY) w->blind = 1;
        int asked = !inside || top || code == E_GONE;
        truth(t, "canHit", asked ? top && me && CFEqual(top, me) : answers(v[VISIBLE],"boolValue") && SEND(_Bool)(v[VISIBLE], sel_registerName("boolValue"))); truth(t, "hitVerified", asked);
        Point pixel = {c.x * q->scale, c.y * q->scale}; place(t, "hitTestPoint", pixel); place(t, "hitTestPointLogical", c);
        if(top) CFRelease(top);
        if(asked && q->merge) (void)fresh(&w->tried, me);
    }
    if(depth > 0 && !mute){
        id children = ask(e,"children"); unsigned long n = count_of(children); some = 0;
        if(n){
            name(t, "children"); add(t, "[", 1);
            for(unsigned long i = 0; i < n && w->left > 0 && !stopped(w); i++){ if(some++) add(t, ",", 1); if(w->collect) (void)fresh(&w->inside, ref_of(item(children, i))); element(w, item(children, i), depth - 1); }
            add(t, "]", 1);
        }
    }
    add(t, "}", 1);
    objc_autoreleasePoolPop(pool);
}
/* `source`: which list of the application it is from, NULL = the only one. */
static int show(Walk *w, id e, int depth, const char *source){
    void *ref = ref_of(e);
    if(!e || w->left <= 0 || w->shown >= w->q->max || pid_of(ref) == getpid() || !fresh(&w->seen, ref)) return 0;      /* in this order: the places in `seen` are those of the answer */
    add(&w->out, w->shown++ ? "," : "[", 1); element(w, e, depth);
    if(source && !w->out.failed && w->out.s[w->out.n - 1] == '}'){ w->out.s[--w->out.n] = 0; name(&w->out, "source"); quoted(&w->out, source); add(&w->out, "}", 1); }
    return 1;
}

/* Main thread. A question to the whole system could end in our own process. The background engine is a process without an application object: it has nothing on the screen but the contexts it
   shows itself (until 0.44 it counted as ours, and no element read from a script there had a tried centre: hitVerified was false everywhere). */
static int ours_on_screen(void){
    id app = ask(kind("UIApplication"), "sharedApplication");
    if(moc_input_contexts_shown()) return 1;
    return app && (!answers(app,"applicationState") || SEND(long)(app, sel_registerName("applicationState")) != 2 /* background */);
}

/* ---------- one query ---------- */
static void why(char *to, size_t cap, const char *form, ...){ if(!to || !cap) return; va_list a; va_start(a, form); vsnprintf(to, cap, form, a); va_end(a); }
/* Asks at points of a grid. For pages that keep their elements out of the list. */
static void sample(Walk *w, void *root){
    double step = w->q->spacing >= 8 ? w->q->spacing : 40;
    for(double y = step / 2; y < w->h; y += step) for(double x = step / 2; x < w->w; x += step){
        if(stopped(w) || w->shown >= w->q->max) return;
        void *pool = objc_autoreleasePoolPush(), *found = NULL;
        if(!ax.hit(root, (float)x, (float)y, &found) && found && pid_of(found) != getpid()){
            id e = element_of(found);
            if(utf8(ask(e,"label")) || utf8(ask(e,"value")) || utf8(ask(e,"identifier"))) show(w, e, w->q->depth, NULL);
        }
        if(found) CFRelease(found);
        objc_autoreleasePoolPop(pool);
    }
}
/* hit_test = true of the original (compared on the home screen and in Settings with the keyboard, 2026-12-27): the lists first, then the points of a grid, row by row from half a step. An element that
   is met for the first time is either known from the lists (`duplicate`) or new, and then comes at the end. One with children covers its frame: the points inside are not asked. A new one with children has
   them in its own answer: elements of the top level that are below it are left out, and it is left out itself when its children lead back to it (the pages of the home screen do). */
static int known(const Set *w, void *ref){ for(int i = 0; ref && i < w->n; i++) if(CFEqual(w->p[i], ref)) return i; return -1; }
static void grid(Walk *w, void *root){
    enum { AREAS_MOST = 64 };
    double step = w->q->spacing >= 8 ? w->q->spacing : 40; Rect area[AREAS_MOST]; int areas = 0; Set met; memset(&met, 0, sizeof met);
    w->gone = calloc(MOST, 1);
    for(double y = step / 2; y < w->h; y += step) for(double x = step / 2; x < w->w; x += step){
        if(stopped(w) || w->late || w->shown >= w->q->max || !w->gone) goto end;
        int covered = 0; for(int i = 0; i < areas && !covered; i++) covered = x >= area[i].x && y >= area[i].y && x < area[i].x + area[i].w && y < area[i].y + area[i].h;
        if(covered){ w->skipped++; continue; }
        void *pool = objc_autoreleasePoolPush(), *found = NULL; double start = seconds(); int code = ax.hit(root, (float)x, (float)y, &found);
        if(seconds() - start > 1) w->late = 1;
        if(!code && found && pid_of(found) != getpid() && fresh(&met, found)){
            id e = element_of(found);
            if(known(&w->seen, found) >= 0) w->again++;
            else { w->collect = 1; if(show(w, e, w->q->depth, "hitTest.grid")) w->found++; w->collect = 0; for(int i = 0; i < w->seen.n && i < MOST && w->inside.n; i++) if(known(&w->inside, w->seen.p[i]) >= 0) w->gone[i] = 1; set_free(&w->inside); }
            if(w->q->depth > 0 && areas < AREAS_MOST && answers(e,"frame") && count_of(ask(e,"children"))) area[areas++] = SEND(Rect)(e, sel_registerName("frame"));
        }
        if(found) CFRelease(found);
        objc_autoreleasePoolPop(pool);
    }
end:
    w->covers = areas; set_free(&met);
}
/* What the original adds to the first list in a snapshot (its `source` fields and `sourceCounts`, compared on the home screen and in Settings on 2026-12-26): the elements the application can give
   the keyboard focus to, which are the cells and windows with their `children`, then what is visible in every window of the application (the status bar of SpringBoard). The windows themselves
   are only counted. The answer ends with an item { "sources": { list = number }, "partial": … }. A list that takes more than a second ends this part, not the answer. */
static id further(Walk *w, id e, const char *list){
    if(w->late || stopped(w)) return NULL;
    double start = seconds(); id l = ask(e, list); if(seconds() - start > 1) w->late = 1;
    return l;
}
static const char FOCUS[] = "app.numeric.nativeFocusableElements", WINDOWS[] = "app.numeric.privateChildren", IN_WINDOW[] = "window.numeric.visibleElements";
typedef struct { unsigned long first, focus, windows; int inside; } Lists;
static void merge(Walk *w, id app, int depth, Lists *found){
    int inside = 0; id focus = further(w, app, "nativeFocusableElements"), windows = NULL; unsigned long nf = count_of(focus), nw;
    for(unsigned long i = 0; i < nf && w->shown < w->q->max && !stopped(w); i++) show(w, item(focus, i), depth, FOCUS);
    windows = further(w, app, "children"); nw = count_of(windows);
    for(unsigned long i = 0; i < nw && w->shown < w->q->max && !w->late && !stopped(w); i++){
        void *pool = objc_autoreleasePoolPush(); id win = item(windows, i), l = NULL; void *ref = ref_of(win);
        if(ref && pid_of(ref) != getpid()){ ax.timeout(ref, TIMEOUT); l = further(w, win, "visibleElements"); }
        for(unsigned long k = 0, n = count_of(l); k < n && w->shown < w->q->max && !stopped(w); k++) inside += show(w, item(l, k), depth, IN_WINDOW);
        objc_autoreleasePoolPop(pool);
    }
    found->focus = nf; found->windows = nw; found->inside = inside;
}
/* The last item of the answer. "removed": places in it, from 0, that do not count. */
static void facts(Walk *w, const Lists *l){
    Text *t = &w->out; add(t, ",{\"sources\":{", 13); if(l->first) number(t, "app.explorerElements", (double)l->first);
    if(l->focus) number(t, FOCUS, (double)l->focus);
    if(l->windows) number(t, WINDOWS, (double)l->windows);
    if(l->inside) number(t, IN_WINDOW, l->inside);
    if(w->q->hits) number(t, "hitTest.center", w->tried.n);
    if(w->found) number(t, "hitTest.grid", w->found);
    if(w->covers) number(t, "hitTest.grid.coveredRect", w->covers);
    if(w->skipped) number(t, "hitTest.grid.coveredRectSkipped", w->skipped);
    if(w->again) number(t, "hitTest.grid.duplicate", w->again);
    add(t, "}", 1); truth(t, "partial", w->late);
    if(w->gone){ int some = 0; char b[16]; name(t, "removed"); add(t, "[", 1); for(int i = 0; i < w->seen.n && i < MOST; i++) if(w->gone[i]){ snprintf(b, sizeof b, "%s%d", some++ ? "," : "", i); word(t, b); } add(t, "]", 1); }
    add(t, "}", 1);
}
static char *walk(const MocElementQuery *q, int turns, char *reason, size_t cap){
    Walk w; memset(&w, 0, sizeof w); w.q = q; w.left = MOST;
    double pw = 0, ph = 0; if(moc_host_screen_size(&pw,&ph) || !(q->scale > 0)){ why(reason, cap, "không rõ màn hình"); return NULL; }
    w.w = pw / q->scale; w.h = ph / q->scale;
    void *root = q->pid ? ax.app(q->pid) : NULL; int code = 0, depth = q->depth < 0 ? 0 : q->depth > 20 ? 20 : q->depth;
    if(q->pid && !root){ why(reason, cap, "không có tiến trình %d", q->pid); return NULL; }
    if(root) ax.timeout(root, TIMEOUT);
    for(int turn = 0; turn < turns && !w.shown && !stopped(&w); turn++){
        if(turn) usleep(100000);                                                                /* just started or just switched on: the application needs a moment to load its descriptions */
        void *pool = objc_autoreleasePoolPush(); double start = seconds();
        if(q->x >= 0){
            void *found = NULL; if(!root && ours_on_screen()){ code = E_OURS; objc_autoreleasePoolPop(pool); break; }
            code = ax.hit(root ? root : ax.system, (float)(q->x / q->scale), (float)(q->y / q->scale), &found);
            if(found && pid_of(found) != getpid()) show(&w, element_of(found), depth, NULL);
            if(found) CFRelease(found);
        } else {
            static const char *const FROM[] = {"explorerElements","visibleElements","children"};
            id e = element_of(root), list = NULL; int last = turn == turns - 1;
            for(int i = 0; i < (q->children && last ? 3 : 2) && !count_of(list) && !stopped(&w); i++) list = ask(e, FROM[i]);
            code = count_of(list) ? 0 : ax.error();
            unsigned long n = count_of(list);
            for(unsigned long i = 0; i < n && w.shown < q->max && !stopped(&w); i++) show(&w, item(list, i), depth, q->merge || q->sample == 2 ? "app.explorerElements" : NULL);
            Lists all = {n, 0, 0, 0};
            if(w.shown && q->merge && !stopped(&w)) merge(&w, e, depth, &all);
            if(q->sample == 2 && (w.shown || last) && !stopped(&w)) grid(&w, root);
            if(w.shown && (q->merge || q->sample == 2) && !stopped(&w)) facts(&w, &all);
            if(!w.shown && q->sample == 1 && last) sample(&w, root);
        }
        objc_autoreleasePoolPop(pool);
        if((code == E_GONE && q->x >= 0) || (!w.shown && seconds() - start > 1)) break;         /* nothing at that place; or no answer in time */
    }
    if(root) CFRelease(root);
    known_free(&w);
    set_free(&w.seen); set_free(&w.tried); set_free(&w.inside); free(w.gone);
    if(w.shown) add(&w.out, "]", 1);
    if(w.hung) why(reason, cap, "ứng dụng ngừng trả lời giữa chừng");
    else if(stopped(&w)) why(reason, cap, "đã dừng");
    else if(w.out.failed) why(reason, cap, "không đủ bộ nhớ");
    else if(!w.shown) why(reason, cap, code == E_OURS ? "XtouchPR đang hiện trên màn hình" : code ? "ứng dụng không trả lời (AX %d)" : "không có phần tử nào", code);
    else return w.out.s;
    free(w.out.s); return NULL;
}

/* ---------- the main thread ---------- */
typedef struct {
    MocElementQuery q; int turns, holders, over, started; dispatch_semaphore_t done;
    int point; double x, y; void *found; int code;                                              /* only the element at a point, in points */
    char *text, reason[160];
} Job;
static int job_over(void *j){ return __atomic_load_n(&((Job*)j)->over, __ATOMIC_ACQUIRE); }
static void job_drop(Job *j){ if(__atomic_sub_fetch(&j->holders, 1, __ATOMIC_ACQ_REL)) return; free(j->text); if(j->found) CFRelease(j->found); dispatch_release(j->done); free(j); }
static void job_run(void *p){
    Job *j = p; void *pool = objc_autoreleasePoolPush();
    __atomic_store_n(&j->started, 1, __ATOMIC_RELEASE);
    if(job_over(j)) {} else if(j->point) j->code = ours_on_screen() ? E_OURS : ax.hit(ax.system, (float)j->x, (float)j->y, &j->found); else j->text = walk(&j->q, j->turns, j->reason, sizeof j->reason);
    objc_autoreleasePoolPop(pool);
    dispatch_semaphore_signal(j->done); job_drop(j);
}
/* 1 = done. Gives up when the script is stopped, when the main thread is busy for three seconds, and when an answer takes ten. */
static int job_wait(Job *j, const MocElementQuery *q){
    j->holders = 2; j->q.stop = job_over; j->q.ctx = j;
    dispatch_async_f(dispatch_get_main_queue(), j, job_run);
    for(int i = 0; i < 200; i++){
        if(!dispatch_semaphore_wait(j->done, dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC))) return 1;
        if((q->stop && q->stop(q->ctx)) || (i >= 60 && !__atomic_load_n(&j->started, __ATOMIC_ACQUIRE))) break;
    }
    __atomic_store_n(&j->over, 1, __ATOMIC_RELEASE); return 0;
}
static Job *job(void){ Job *j = calloc(1, sizeof *j); if(j && !(j->done = dispatch_semaphore_create(0))){ free(j); j = NULL; } return j; }
/* The topmost element at a point in points, of any other application, retained. */
static void *hit_anything(const MocElementQuery *q, double x, double y, int *code){
    void *found = NULL;
    if(pthread_main_np()){ *code = ours_on_screen() ? E_OURS : ax.hit(ax.system, (float)x, (float)y, &found); return found; }
    Job *j = job(); if(!j) return NULL;
    j->point = 1; j->x = x; j->y = y;
    if(job_wait(j, q)){ found = j->found; *code = j->code; j->found = NULL; } else *code = E_BUSY;
    job_drop(j); return found;
}

/* ---------- the accessibility switch ---------- */
/* Applications describe their controls only while the system-wide preference "application accessibility" is on. It is usually on already; where it is not, a query turns it on, and
   moc_input_elements_end gives it back. The file g_marker exists while the preference is ours, so that the next start gives it back after a crash. */
static pthread_mutex_t g_switch = PTHREAD_MUTEX_INITIALIZER;
static int g_ours; static unsigned g_had; static char g_marker[1024];
static void open_preferences(void){ dlopen("/usr/lib/libAccessibility.dylib", RTLD_LAZY); }
static int preference(const char *name){ static pthread_once_t once = PTHREAD_ONCE_INIT; pthread_once(&once, open_preferences); int (*f)(void) = (int(*)(void))dlsym(RTLD_DEFAULT, name); return f ? f() & 0xFF : -1; }
static void set_accessibility(int on){ void (*f)(int) = (void(*)(int))dlsym(RTLD_DEFAULT, "_AXSApplicationAccessibilitySetEnabled"); if(f) f(on); }
/* Features that need the preference: one that came on while it was ours keeps it. */
static unsigned features(void){
    static const char *const BY[] = {"_AXSVoiceOverTouchEnabled","_AXSAssistiveTouchEnabled","_AXSAssistiveTouchScannerEnabled","_AXSCommandAndControlEnabled","_AXSFullKeyboardAccessEnabled","_AXSGuidedAccessEnabled","_AXSZoomTouchEnabled","_AXSSpeakThisEnabled","_AXSAutomationEnabled"};
    unsigned on = 0; for(size_t i = 0; i < sizeof BY / sizeof *BY; i++) if(preference(BY[i]) > 0) on |= 1u << i;
    return on;
}
static void give_back(void){ if(!(features() & ~g_had)) set_accessibility(0); if(*g_marker) unlink(g_marker); g_ours = 0; }
static int switch_on(const MocElementQuery *q){                                                 /* 1 = it was off until now */
    int turned = 0;
    pthread_mutex_lock(&g_switch);
    if(!preference("_AXSApplicationAccessibilityEnabled") && !(q->stop && q->stop(q->ctx))){    /* a stopped script has already given it back: do not start again */
        g_had = features();
        if(*g_marker){ int f = open(g_marker, O_CREAT | O_TRUNC | O_WRONLY | O_CLOEXEC, 0644); if(f >= 0){ dprintf(f, "%u\n", g_had); fsync(f); close(f); } }
        g_ours = turned = 1; set_accessibility(1);
    }
    pthread_mutex_unlock(&g_switch);
    for(int i = 0; turned && i < 16 && !(q->stop && q->stop(q->ctx)); i++) usleep(50000);       /* the first answers after the change are incomplete */
    return turned;
}
void moc_input_elements_end(void){ pthread_mutex_lock(&g_switch); if(g_ours) give_back(); pthread_mutex_unlock(&g_switch); }
void moc_input_elements_recover(const char *marker){
    pthread_mutex_lock(&g_switch);
    snprintf(g_marker, sizeof g_marker, "%s", marker);
    FILE *f = g_ours ? NULL : fopen(g_marker, "r");
    if(f){ if(fscanf(f, "%u", &g_had) != 1) g_had = 0; fclose(f); (void)preference("_AXSApplicationAccessibilityEnabled"); give_back(); }
    pthread_mutex_unlock(&g_switch);
}

char *moc_input_elements(const MocElementQuery *q, char *reason, size_t cap){
    if(!ready()){ why(reason, cap, "iOS này không có %s", ax.missing); return NULL; }
    if(!q->pid && q->x < 0){ why(reason, cap, "không rõ ứng dụng"); return NULL; }
    if(q->pid == getpid()){ why(reason, cap, "tiến trình này phải đọc bằng UIKit"); return NULL; }
    int turns = switch_on(q) ? 40 : q->x >= 0 ? 1 : 3; char *text = NULL;
    if(pthread_main_np() || (q->pid && !moc_input_contexts_shown())) text = walk(q, turns, reason, cap);
    else for(turns = turns > 3 ? 4 : turns; turns > 0 && !text; turns--){                       /* no sleeping on the main thread: a query that finds nothing is asked again from here */
        Job *j = job(); if(!j){ why(reason, cap, "không đủ bộ nhớ"); break; }
        j->q = *q; j->turns = 1; if(turns > 1){ j->q.children = 0; if(q->sample == 1) j->q.sample = 0; }
        int done = job_wait(j, q);
        if(done){ text = j->text; j->text = NULL; why(reason, cap, "%s", j->reason); } else why(reason, cap, "luồng giao diện đang bận");
        job_drop(j);
        if(!done || (q->stop && q->stop(q->ctx))) break;
        if(!text && turns > 1) usleep(100000);
    }
    if(q->stop && q->stop(q->ctx)) moc_input_elements_end();                                    /* the script may have ended before this query turned the switch on */
    return text;
}

/* ---------- observers: what applications announce (ui_element.observe) ---------- */
/* AXObserver of AXRuntime, as on macOS: one observer for each process that is watched, its run loop source on the main run loop; notifications are numbers on iOS (1000 screen changed, 1001
   layout changed, 1008 announcement, 1009 page scrolled). The callback only notes what arrived; the script's thread reads the elements when it takes the events, so the main thread never waits
   for another application here. Without a pid the system-wide element is watched. A watcher is known by a number: nothing of the callback can point at freed memory.
   NOT YET RUN ON A PHONE: the declarations below are the public ones of macOS with the notification as a number; every refusal of iOS reaches the script as its AXError. */
enum { WATCHED = 8, WAITING = 256, E_NO_OBSERVER = -25203, E_UNSUPPORTED = -25205, E_FAILED = -25200 };
typedef struct Event { struct Event *next; long notification; void *element; char *data; } Event;
typedef struct Watcher { struct Watcher *next; int id, count; struct { int pid; void *observer; } on[WATCHED]; Event *first, *last; int waiting; } Watcher;
static struct {
    int (*create)(int, void *, void **), (*create_info)(int, void *, void **), (*add)(void *, void *, void *, void *), (*remove)(void *, void *, void *);
    void *(*source)(void *), *(*main_loop)(void); void (*join)(void *, void *, void *), (*leave)(void *, void *, void *); void **modes;
} wx;
static pthread_mutex_t g_watch = PTHREAD_MUTEX_INITIALIZER;
static Watcher *g_watchers; static int g_watch_id;
static void watch_load(void){
    wx.create = (int(*)(int,void*,void**))dlsym(RTLD_DEFAULT, "AXObserverCreate"); wx.create_info = (int(*)(int,void*,void**))dlsym(RTLD_DEFAULT, "AXObserverCreateWithInfoCallback");
    wx.add = (int(*)(void*,void*,void*,void*))dlsym(RTLD_DEFAULT, "AXObserverAddNotification"); wx.remove = (int(*)(void*,void*,void*))dlsym(RTLD_DEFAULT, "AXObserverRemoveNotification");
    wx.source = (void*(*)(void*))dlsym(RTLD_DEFAULT, "AXObserverGetRunLoopSource"); wx.main_loop = (void*(*)(void))dlsym(RTLD_DEFAULT, "CFRunLoopGetMain");
    wx.join = (void(*)(void*,void*,void*))dlsym(RTLD_DEFAULT, "CFRunLoopAddSource"); wx.leave = (void(*)(void*,void*,void*))dlsym(RTLD_DEFAULT, "CFRunLoopRemoveSource"); wx.modes = (void**)dlsym(RTLD_DEFAULT, "kCFRunLoopCommonModes");
}
static int watch_ready(void){ static pthread_once_t once = PTHREAD_ONCE_INIT; if(!ready()) return 0; pthread_once(&once, watch_load); return (wx.create || wx.create_info) && wx.add && wx.remove && wx.source && wx.main_loop && wx.join && wx.leave && wx.modes && *wx.modes; }
static Watcher *watcher(int which){ for(Watcher *w = g_watchers; w; w = w->next) if(w->id == which) return w; return NULL; }      /* with g_watch held */
static void event_free(Event *e){ if(e->element) CFRelease(e->element); free(e->data); free(e); }
/* Main thread, from the run loop. `info`: what came along (the text of an announcement, the element a page wants looked at), or NULL. */
static void arrived(void *observer, void *element, void *notification, void *info, void *refcon){
    (void)observer;
    Event *e = calloc(1, sizeof *e); if(!e) return;
    void *pool = objc_autoreleasePoolPush();
    e->notification = (long)notification;
    if((unsigned long)notification >= 0x10000){ const char *name = utf8((id)notification); e->notification = 0; if(name) e->data = strdup(name); }      /* a name instead of a number: passed on as it came */
    if(info && ax.system && CFGetTypeID(info) == CFGetTypeID(ax.system)){ if(!element) element = info; }
    else if(info && !e->data){ const char *said = utf8((id)info); if(said) e->data = strdup(said); }
    if(element && ax.system && CFGetTypeID(element) == CFGetTypeID(ax.system)) e->element = (void *)CFRetain(element);
    objc_autoreleasePoolPop(pool);
    pthread_mutex_lock(&g_watch);
    Watcher *w = watcher((int)(long)refcon);
    if(w){
        if(w->waiting >= WAITING){ Event *old = w->first; w->first = old->next; if(!w->first) w->last = NULL; w->waiting--; event_free(old); }      /* a script that never looks: the oldest go */
        if(w->last) w->last->next = e; else w->first = e;
        w->last = e; w->waiting++; e = NULL;
    }
    pthread_mutex_unlock(&g_watch);
    if(e) event_free(e);
}
static void arrived_plain(void *observer, void *element, void *notification, void *refcon){ arrived(observer, element, notification, NULL, refcon); }
int moc_input_observe_open(void){
    if(!watch_ready()) return 0;
    Watcher *w = calloc(1, sizeof *w); if(!w) return 0;
    MocElementQuery q; memset(&q, 0, sizeof q); (void)switch_on(&q);                             /* applications announce nothing while the accessibility switch is off */
    pthread_mutex_lock(&g_watch); w->id = ++g_watch_id; w->next = g_watchers; g_watchers = w; int which = w->id; pthread_mutex_unlock(&g_watch);
    return which;
}
/* add != 0: watch `notification` of the process (0: of the whole system); otherwise stop watching it. The AXError of iOS; 0 = done. */
int moc_input_observe_change(int which, int add, long notification, int pid){
    if(!watch_ready()) return E_UNSUPPORTED;
    if(pid == getpid()) return E_UNSUPPORTED;                                                   /* AXRuntime is never asked about this process */
    int code = 0; void *element = pid ? ax.app(pid) : (void *)CFRetain(ax.system), *observer = NULL, *made = NULL;
    if(!element) return E_FAILED;
    int target = pid ? pid : pid_of(ax.system);
    pthread_mutex_lock(&g_watch);
    Watcher *w = watcher(which);
    if(!w) code = E_NO_OBSERVER;
    else{
        for(int i = 0; i < w->count; i++) if(w->on[i].pid == pid) observer = w->on[i].observer;
        if(!observer && !add) code = 0;                                                         /* nothing of that process is watched: nothing to stop */
        else if(!observer && w->count == WATCHED) code = E_FAILED;
        else if(!observer){
            code = wx.create_info ? wx.create_info(target, (void *)arrived, &made) : wx.create(target, (void *)arrived_plain, &made);
            if(!code && !made) code = E_FAILED;
            if(!code){ observer = made; w->on[w->count].pid = pid; w->on[w->count++].observer = made; void *source = wx.source(made); if(source) wx.join(wx.main_loop(), source, *wx.modes); }
        }
        if(!code && observer) code = add ? wx.add(observer, element, (void *)notification, (void *)(long)which) : wx.remove(observer, element, (void *)notification);
    }
    pthread_mutex_unlock(&g_watch);
    CFRelease(element);
    return code;
}
/* What arrived since the last call, as a JSON list of { "notification": n, "pid": p, "data": "text", "element": { … } } ("[]": nothing). NULL: no such watcher. The caller frees it.
   Not on the main thread: the elements are read here. */
char *moc_input_observe_take(int which, double scale){
    pthread_mutex_lock(&g_watch);
    Watcher *w = watcher(which); Event *list = w ? w->first : NULL; if(w){ w->first = w->last = NULL; w->waiting = 0; }
    pthread_mutex_unlock(&g_watch);
    if(!w) return NULL;
    MocElementQuery q; memset(&q, 0, sizeof q); q.scale = scale > 0 ? scale : 1; q.x = q.y = -1; q.max = 1;
    Walk walk_; memset(&walk_, 0, sizeof walk_); walk_.q = &q; walk_.left = MOST;
    double pw = 0, ph = 0; if(!moc_host_screen_size(&pw, &ph)){ walk_.w = pw / q.scale; walk_.h = ph / q.scale; }
    Text *t = &walk_.out; add(t, "[", 1);
    for(Event *e = list, *next; e; e = next){
        next = e->next;
        void *pool = objc_autoreleasePoolPush(); int pid = e->element ? pid_of(e->element) : 0;
        if(t->n > 1) add(t, ",", 1);
        add(t, "{", 1); number(t, "notification", (double)e->notification); number(t, "pid", pid);
        if(e->data){ name(t, "data"); quoted(t, e->data); }
        if(e->element && pid && pid != getpid() && !pthread_main_np()){ ax.timeout(e->element, TIMEOUT); name(t, "element"); element(&walk_, element_of(e->element), 0); }
        add(t, "}", 1);
        objc_autoreleasePoolPop(pool); event_free(e);
    }
    add(t, "]", 1);
    known_free(&walk_);
    if(t->failed){ free(t->s); return strdup("[]"); }
    return t->s;
}
/* 0: every watcher (the end of the script). */
void moc_input_observe_close(int which){
    pthread_mutex_lock(&g_watch);
    for(Watcher **p = &g_watchers; *p; ){
        Watcher *w = *p; if(which && w->id != which){ p = &w->next; continue; }
        *p = w->next;
        for(int i = 0; i < w->count; i++){ void *source = wx.source(w->on[i].observer); if(source) wx.leave(wx.main_loop(), source, *wx.modes); CFRelease(w->on[i].observer); }
        for(Event *e = w->first, *next; e; e = next){ next = e->next; event_free(e); }
        free(w);
    }
    pthread_mutex_unlock(&g_watch);
}
#else
typedef int moc_compat_elements_translation_unit_placeholder;
#endif
