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
    unsigned page, usage;
    int simulated;                              /* sent by this application */
    uint64_t sender;
} MocInputEvent;
/* Calls `seen` on a thread of its own for every touch and key of the device until called with NULL. 0 = watching, 1 = not available. Two independent places: */
enum { MOC_WATCH_SCRIPT = 0, MOC_WATCH_OVERLAY = 1 };
int moc_input_watch(int place, void (*seen)(const MocInputEvent *));

/* Virtual HID device (needs com.apple.hid.manager.user-access-device). Properties: `text` or, when NULL, `number`. NULL = refused, reason in `err`. */
typedef struct { const char *key, *text; long long number; } MocInputProperty;
void *moc_input_device_open(const MocInputProperty *properties, int count, const unsigned char *descriptor, size_t length, char *err, size_t cap);
int moc_input_device_report(void *device, const unsigned char *report, size_t length);      /* 0 = delivered */
void moc_input_device_close(void *device);

/* JSON array of elements: of the application `pid` (x < 0), or the one at the pixel (x, y). NULL = nothing readable. Caller frees. Any thread but the main one, in an autorelease pool. */
char *moc_input_elements(int pid, double x, double y, double scale, int depth, int max, int (*stop)(void *), void *ctx);
void moc_input_elements_end(void);              /* gives back the accessibility switch when it was off before */

/* `layer` (CALayer, in points) above every application; never takes touches. NULL = not available. */
void *moc_input_layer_show(void *layer, double level);
void moc_input_layer_hide(void *shown);
/* A window's rendering context above every application, for a window of an application in the background. 0 = done. */
int moc_input_context_show(unsigned context, double level);
int moc_input_context_hide(unsigned context);
unsigned moc_input_window_context(void *window);               /* UIWindow that stays drawable in the background; 0 = has no context */
int moc_input_layer_private(void *layer, int on);               /* left out of screenshots and recordings. 0 = done */
void moc_input_web_prepare(void *configuration);                /* WKWebViewConfiguration: its pages keep running while the application is behind another one, where iOS allows it */

/* Text typed without a keyboard (Unicode HID event). 0 = sent. */
int moc_hid_unicode(const char *utf8);
/* iOS/HID.c */
void moc_hid_hand(int open);
void moc_hid_touch_accuracy(double value);
int moc_hid_is_ours(uint64_t stamp);
void moc_hid_release_touches(void);
#endif
