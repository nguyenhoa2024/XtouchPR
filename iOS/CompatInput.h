/* Host side of Lua/compat/input.c: input events of the whole device, virtual HID devices, text elements of other applications, layers above every application. */
#ifndef MOC_COMPAT_INPUT_H
#define MOC_COMPAT_INPUT_H
#include <stddef.h>
#include <stdint.h>
/* One finger or key. x, y in portrait pixels. */
typedef struct {
    int touch;                                  /* 1 finger, 0 key */
    int phase;                                  /* 0 down, 1 move, 2 up */
    int finger; double x, y, pressure, twist, accuracy;
    int part, parts;                            /* one event names every finger of the hand: which one this is, of how many */
    unsigned page, usage;
    int simulated;                              /* sent by this application */
    uint64_t sender;
} MocInputEvent;
/* Calls `seen` on a thread of its own for every touch and key of the device until called with NULL. 0 = watching, 1 = not available. Independent places: */
enum { MOC_WATCH_SCRIPT = 0, MOC_WATCH_OVERLAY = 1, MOC_WATCH_CATCH = 2, MOC_WATCH_PLACES = 3 };
int moc_input_watch(int place, void (*seen)(const MocInputEvent *));

/* Virtual HID device (needs com.apple.hid.manager.user-access-device). Properties: `text` or, when NULL, `number`, a yes or no with `truth`. NULL = refused, reason in `err`. */
typedef struct { const char *key, *text; long long number; int truth; } MocInputProperty;
void *moc_input_device_open(const MocInputProperty *properties, int count, const unsigned char *descriptor, size_t length, char *err, size_t cap);
int moc_input_device_report(void *device, const unsigned char *report, size_t length);      /* 0 = delivered */
void moc_input_device_close(void *device);

/* Text elements: iOS/CompatElements.c. */
typedef struct {
    int pid;                                    /* 0, only with a point: whatever application is in front there. Never our own: OwnElements in CompatInput.swift */
    double x, y;                                /* the element at this pixel, or x < 0: all of the application */
    double scale;                               /* pixels per point */
    int depth, max;                             /* levels of children; elements of the top level */
    int children;                               /* no list: the children of the application instead */
    int sample; double spacing;                 /* 1 = no list: ask at the points of a grid instead, 2 = the lists, then the grid (the last item is as with `merge`, "removed" are places that do not count); points between two of them */
    int merge;                                  /* of a whole application: also its focusable containers and what its windows show; every element says its `source`, the last item is { "sources", "partial" } */
    int hits, no_visible, no_map;               /* add whether a touch would reach the element; leave out properties that cost a question */
    int (*stop)(void *); void *ctx;
} MocElementQuery;
/* JSON array of elements. NULL = nothing readable, reason in `why`. Caller frees. On a thread of its own, which it may keep for seconds after `stop` when the application hangs. */
char *moc_input_elements(const MocElementQuery *query, char *why, size_t cap);
const char *moc_input_trait(int i, unsigned long long *bit);    /* names of the trait bits, NULL after the last one */
void moc_input_elements_end(void);              /* gives back the accessibility switch when it was off before */
void moc_input_elements_recover(const char *marker);            /* once at the start: file that remembers the switch; what a crash left on is given back */
/* ui_element.observe (iOS/CompatElements.c). open: a watcher's number, 0 when this iOS has no AXObserver. change: watch (add != 0) or stop watching one notification number of a process (0: the
   whole system); the AXError of iOS, 0 = done, -25203 = no such watcher. take: what arrived since the last call as a JSON list, NULL when there is no such watcher (the caller frees it; not on
   the main thread). close: 0 = every watcher. */
int moc_input_observe_open(void);
int moc_input_observe_change(int id, int add, long notification, int pid);
char *moc_input_observe_take(int id, double scale);
void moc_input_observe_close(int id);
int moc_input_contexts_shown(void);             /* contexts of this process above other applications */

/* `layer` (CALayer, in points) above every application; never takes touches. NULL = not available. */
void *moc_input_layer_show(void *layer, double level);
void moc_input_layer_hide(void *shown);
/* A window's rendering context above every application, for a window of an application in the background. 0 = done. */
int moc_input_context_show(unsigned context, double level);
int moc_input_context_hide(unsigned context);
unsigned moc_input_window_context(void *window);               /* UIWindow that stays drawable in the background; 0 = has no context */
int moc_input_layer_private(void *layer, int on);               /* left out of screenshots and recordings. 0 = done */
/* Module secureview: a UIView of the script that screenshots and recordings leave out. The work is done on the main thread; `view`, `arg` = UIView. */
enum { MOC_SECURE_CREATE, MOC_SECURE_PRIVATE, MOC_SECURE_THROUGH, MOC_SECURE_ADD, MOC_SECURE_RELEASE };
void *moc_input_secure_view(int op, void *view, void *arg, int on);      /* create: the view, owned by the caller; the others: not NULL = done */
void moc_input_web_prepare(void *configuration);                /* WKWebViewConfiguration: its pages keep running while the application is behind another one, where iOS allows it */

/* Text typed without a keyboard (Unicode HID event). 0 = sent. */
int moc_hid_unicode(const char *utf8);
/* iOS/HID.c */
void moc_hid_hand(int open);
void moc_hid_touch_accuracy(double value);
void moc_hid_touch_mode(int mode);
int moc_hid_is_ours(uint64_t stamp);
void moc_hid_release_touches(void);
/* ---- the recorder of hid_start_record, for the application too (iOS/TouchRecorder.swift). lines: one "RA(milliseconds,function,…)" per event, otherwise statements ---- */
int moc_record_begin(int lines);                                /* 0 = it records, 1 = it did already, 2 = the system refuses */
char *moc_record_end(void);                                     /* what was recorded, free() */
int moc_record_on(void);
#endif
