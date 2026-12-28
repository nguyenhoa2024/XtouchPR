#include "Bridge.h"
#include "SystemControl.h"
#include "KeyNames.h"
#if defined(__APPLE__)
#include <TargetConditionals.h>
#endif

// Backend bơm sự kiện HID thật cho iOS (IOKit). CHỈ có tác dụng trên iOS.
// ⚠️ KHÔNG build/chạy được trên Linux. Trên macOS build vẫn LINK được vì ta nạp hàm IOKit
//    riêng tư bằng dlsym lúc chạy (không phụ thuộc symbol khi link) — nếu máy không có
//    (không jailbreak / sai bản iOS) thì no-op, không crash. Chỉ xác minh thật trên thiết bị.
#if defined(__APPLE__) && TARGET_OS_IOS

#include <CoreFoundation/CoreFoundation.h>
#include <mach/mach_time.h>
#include <dlfcn.h>
#include <strings.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <pthread.h>
#include <stdatomic.h>

/* Khai báo host hook dùng trong file này (định nghĩa ở Automation.swift / stub test). */
extern int moc_host_screen_size(double *w, double *h);

typedef double   IOHIDFloat;
typedef uint32_t IOOptionBits;
typedef struct __IOHIDEvent *IOHIDEventRef;
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;

enum {
    kIOHIDDigitizerEventRange    = 0x00000001,
    kIOHIDDigitizerEventTouch    = 0x00000002,
    kIOHIDDigitizerEventPosition = 0x00000004,
};

typedef IOHIDEventSystemClientRef (*fn_client_create)(CFAllocatorRef);
typedef IOHIDEventRef (*fn_digitizer)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t,
    uint32_t, uint32_t, IOHIDFloat, IOHIDFloat, IOHIDFloat, IOHIDFloat, IOHIDFloat,
    boolean_t, boolean_t, IOOptionBits);
typedef IOHIDEventRef (*fn_finger)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t,
    IOHIDFloat, IOHIDFloat, IOHIDFloat, IOHIDFloat, IOHIDFloat,
    boolean_t, boolean_t, IOOptionBits);
typedef void (*fn_append)(IOHIDEventRef, IOHIDEventRef, IOOptionBits);
typedef void (*fn_dispatch)(IOHIDEventSystemClientRef, IOHIDEventRef);
typedef IOHIDEventRef (*fn_keyboard)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, boolean_t, IOOptionBits);

static fn_client_create p_create;
static fn_digitizer     p_digit;
static fn_finger        p_finger;
static fn_append        p_append;
static fn_dispatch      p_dispatch;
static fn_keyboard      p_keyboard;
static IOHIDEventSystemClientRef gClient;

/* Sending waits a millisecond or two for backboardd. The script does not: one queue of its own keeps the order, the time of an event is that of its creation. Applications get
   every event, but whoever listens to the device (hid_start_record, xxtouch.hid_event, the pages of a script) misses one to five out of twenty that follow each other without a pause (counted on iOS 15.8; none
   with a fifth of a millisecond in between), and a missed "up" leaves a finger on such a page: the queue keeps a distance. */
#if __has_include(<dispatch/dispatch.h>)
#include <dispatch/dispatch.h>
enum { DISTANCE_NS = 100000, AHEAD = 256 };                                  /* AHEAD: events that may wait, less than REMEMBERED. Without an end a script that only moves would leave touches behind, after Stop too */
static dispatch_semaphore_t gRoom;
static void send_now(void *e) {                                            /* turns instead of sleeping: the shortest sleep of iOS is about a millisecond, which made a long swipe take twice its time */
    static uint64_t next, distance;
    if (!distance) { mach_timebase_info_data_t t; mach_timebase_info(&t); distance = (uint64_t)DISTANCE_NS * t.denom / t.numer; }
    while (mach_absolute_time() < next) {}
    p_dispatch(gClient, (IOHIDEventRef)e); CFRelease(e);
    next = mach_absolute_time() + distance; dispatch_semaphore_signal(gRoom);
}
static void make_line(void *line) { gRoom = dispatch_semaphore_create(AHEAD); *(dispatch_queue_t *)line = dispatch_queue_create("com.xtouchpr.touch", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INTERACTIVE, 0)); }
static dispatch_queue_t gLine; static dispatch_once_t gLineMade;
static void send_event(IOHIDEventRef e) {                                  /* takes over the event */
    dispatch_once_f(&gLineMade, &gLine, make_line);
    (void)dispatch_semaphore_wait(gRoom, dispatch_time(DISPATCH_TIME_NOW, 2 * (int64_t)NSEC_PER_SEC));
    dispatch_async_f(gLine, e, send_now);
}
static void nothing(void *unused) { (void)unused; }
void moc_hid_drain(void) { dispatch_once_f(&gLineMade, &gLine, make_line); dispatch_sync_f(gLine, NULL, nothing); }
#else
static void send_event(IOHIDEventRef e) { p_dispatch(gClient, e); CFRelease(e); }
void moc_hid_drain(void) {}
#endif

int moc_hid_type(const char *utf8, int shift_ms);

static void find_all(void) {
    p_create   = (fn_client_create)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCreate");
    p_digit    = (fn_digitizer)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerEvent");
    p_finger   = (fn_finger)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerFingerEvent");
    p_append   = (fn_append)dlsym(RTLD_DEFAULT, "IOHIDEventAppendEvent");
    p_dispatch = (fn_dispatch)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientDispatchEvent");
    p_keyboard = (fn_keyboard)dlsym(RTLD_DEFAULT, "IOHIDEventCreateKeyboardEvent");
    if (p_create && p_digit && p_finger && p_append && p_dispatch) gClient = p_create(kCFAllocatorDefault);
}
#define SEND_RIGHT "com.apple.private.hid.client.event-dispatch"
/* Asked by the script, by the web page and by the settings, each on a thread of its own: whoever comes second waits for the answer. iOS gives a client to every program and then throws the events of
   one without the right away in silence: such a build says "not available" instead of touches that never arrive. */
static int resolve(void) {
    static int right = 2; static pthread_once_t once = PTHREAD_ONCE_INIT; static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
    pthread_once(&once, find_all);
    pthread_mutex_lock(&lock);                                               /* a client that was refused once is asked for again, not given up for the days the background engine lives */
    if (!gClient && p_create && p_digit && p_finger && p_append && p_dispatch) gClient = p_create(kCFAllocatorDefault);
    if (right == 2) right = moc_signed_with(SEND_RIGHT);
    int ok = gClient != 0 && right != 0; pthread_mutex_unlock(&lock); return ok;
}

/* pressure: 0 = that of a finger, a little different every time, as the original sends it; touch:press and touch.move(..., pressure) give one (matters on phones with 3D Touch). twist: angle of the finger in degrees, below 0 = any. */
void moc_hid_touch_full(int phase, int finger, double px, double py, double pressure, double twist);
void moc_hid_touch(int phase, int finger, double px, double py) { moc_hid_touch_full(phase, finger, px, py, 0, -1); }
void moc_hid_touch_force(int phase, int finger, double px, double py, double pressure) { moc_hid_touch_full(phase, finger, px, py, pressure, -1); }
/* backboardd drops a touch that no touch screen could have sent: every event carries the registry id of the built-in one. */
typedef void (*fn_set_int)(IOHIDEventRef, uint32_t, CFIndex);
typedef void (*fn_set_float)(IOHIDEventRef, uint32_t, IOHIDFloat);
typedef void (*fn_set_sender)(IOHIDEventRef, uint64_t);
enum { kDigitizerEventMask = 11 << 16 | 7, kDigitizerRange = 11 << 16 | 8, kDigitizerTouch = 11 << 16 | 9, kDigitizerMajorRadius = 11 << 16 | 20, kDigitizerMinorRadius = 11 << 16 | 21,
       kDigitizerDisplayIntegrated = 11 << 16 | 25, kDigitizerAccuracy = 11 << 16 | 26, kEventIsBuiltIn = 4, kTransducerHand = 3, kDigitizerEventIdentity = 0x20 };
static uint64_t touch_sender(void) {
    static uint64_t sender;
    if (sender) return sender;
    CFArrayRef (*services)(IOHIDEventSystemClientRef) = (CFArrayRef (*)(IOHIDEventSystemClientRef))dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCopyServices");
    Boolean (*conforms)(const void *, uint32_t, uint32_t) = (Boolean (*)(const void *, uint32_t, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDServiceClientConformsTo");
    CFTypeRef (*identity)(const void *) = (CFTypeRef (*)(const void *))dlsym(RTLD_DEFAULT, "IOHIDServiceClientGetRegistryID");
    CFArrayRef all = services && conforms && identity ? services(gClient) : 0;
    for (CFIndex i = 0; all && i < CFArrayGetCount(all) && !sender; i++) {
        const void *service = CFArrayGetValueAtIndex(all, i);
        if (!conforms(service, 0x0D, 0x04)) continue;                 // digitizer page, touch screen
        CFTypeRef id = identity(service); int64_t v = 0;
        if (id && CFNumberGetValue((CFNumberRef)id, kCFNumberSInt64Type, &v)) sender = (uint64_t)v;
    }
    if (all) CFRelease(all);
    if (!sender) sender = 0x8000000817319372ULL;                       // not found: any id is better than none
    return sender;
}

/* Fingers on the glass. Like a real screen, every event names all of them: a finger that did not change is repeated at its place. */
typedef struct { int phase, finger; double x, y, pressure, twist; } FingerChange;                 /* phase: 0 down, 1 move, 2 up */
static struct { int on; double x, y, pressure; } gHeld[32];
static FingerChange gHand[32]; static int gHandN, gHandOpen;
#define ACCURACY 0.009613
static double gAccuracy = ACCURACY; static int gMode;                                                  /* touch.set_accuracy, touch.set_mode: 1 = the finger keeps its angle */
static double chance(void) {                                                                /* 0 to 1, under gTouchLock */
    static uint64_t s; if (!s) s = mach_absolute_time() | 1;
    s ^= s << 13; s ^= s >> 7; s ^= s << 17; return (double)(s >> 11) / 9007199254740992.0;
}
static double finger_pressure(void) { return 1 + (int)(chance() * 17); }                     /* 1 to 17 */
static double finger_twist(void) { return gMode == 1 ? 0 : chance() * 360; }
enum { REMEMBERED = 512 };                                                                 /* a power of two; a fast script is some hundred events ahead of the queue */
static _Atomic uint64_t gSent[REMEMBERED]; static atomic_uint gSentN;                                           /* time stamps of our own events, see moc_hid_is_ours */
static pthread_mutex_t gTouchLock = PTHREAD_MUTEX_INITIALIZER;

static fn_set_int set_int; static fn_set_float set_float; static fn_set_sender set_sender;
static void find_setters(void) {                                                             /* under gTouchLock */
    if (set_int) return;
    set_float = (fn_set_float)dlsym(RTLD_DEFAULT, "IOHIDEventSetFloatValue");
    set_sender = (fn_set_sender)dlsym(RTLD_DEFAULT, "IOHIDEventSetSenderID");
    set_int = (fn_set_int)dlsym(RTLD_DEFAULT, "IOHIDEventSetIntegerValue");
}
/* The first touch would wait some milliseconds for the client and the list of input devices: a thread asks for them when the first script starts. */
static void *prepare(void *unused) {
    (void)unused;
    pthread_mutex_lock(&gTouchLock);
    if (resolve()) { find_setters(); (void)touch_sender(); }
    pthread_mutex_unlock(&gTouchLock);
    return NULL;
}
void moc_hid_prepare(void) {
    static atomic_flag asked = ATOMIC_FLAG_INIT; pthread_t t;
    if (!atomic_flag_test_and_set(&asked) && !pthread_create(&t, NULL, prepare, NULL)) pthread_detach(t);
}

static void send_hand(const FingerChange *change, int n) {
    double w = 0, h = 0;
    if (n <= 0 || moc_host_screen_size(&w, &h) || w <= 0 || h <= 0 || !resolve()) return;
    find_setters();
    uint32_t mask = 0; int touching = 0, landed = 0;
    int place[32]; for (int f = 0; f < 32; f++) place[f] = -1;                                /* finger -> its change */
    for (int i = 0; i < n; i++) {
        const FingerChange *c = &change[i];
        mask |= c->phase == 1 ? kIOHIDDigitizerEventPosition : (kIOHIDDigitizerEventTouch | kIOHIDDigitizerEventRange);
        if (c->phase != 1) landed = 1;
        if (c->finger < 0 || c->finger > 31) continue;
        place[c->finger] = i;
        gHeld[c->finger].on = c->phase != 2; gHeld[c->finger].x = c->x; gHeld[c->finger].y = c->y; gHeld[c->finger].pressure = c->pressure != 0 ? c->pressure : finger_pressure();
    }
    for (int i = 0; i < 32; i++) touching |= gHeld[i].on;
    uint64_t ts = mach_absolute_time();
    gSent[gSentN++ % REMEMBERED] = ts;
    // The hand carries the fingers; its position is that of the first one that changed.
    IOHIDEventRef parent = p_digit(kCFAllocatorDefault, ts, kTransducerHand, 0, 0, mask, 0, change[0].x / w, change[0].y / h, 0, 0, 0, touching, touching, 0);
    if (!parent) return;
    if (set_int) {
        set_int(parent, kDigitizerDisplayIntegrated, 1); set_int(parent, kEventIsBuiltIn, 1);
        set_int(parent, kDigitizerEventMask, (CFIndex)(mask | (landed ? kDigitizerEventIdentity : 0)));
        set_int(parent, kDigitizerRange, touching); set_int(parent, kDigitizerTouch, touching);
    }
    for (int f = 0; f < 32; f++) {                                                           // in the order of their numbers, as the original names them
        if (place[f] < 0 && !gHeld[f].on) continue;
        FingerChange c = {place[f] < 0 ? 1 : change[place[f]].phase, f, gHeld[f].x, gHeld[f].y, gHeld[f].pressure, place[f] < 0 ? -1 : change[place[f]].twist};
        boolean_t down = c.phase != 2;
        IOHIDEventRef child = p_finger(kCFAllocatorDefault, ts, (uint32_t)c.finger, (uint32_t)c.finger + 1,
            c.phase == 1 ? kIOHIDDigitizerEventPosition : (kIOHIDDigitizerEventTouch | kIOHIDDigitizerEventRange),
            c.x / w, c.y / h, 0, down ? c.pressure : 0.0, c.twist < 0 ? finger_twist() : c.twist, down, down, 0);
        if (!child) continue;
        if (set_float) { set_float(child, kDigitizerMajorRadius, 0.04); set_float(child, kDigitizerMinorRadius, 0.04); set_float(child, kDigitizerAccuracy, gAccuracy); }
        if (set_int) set_int(child, kDigitizerDisplayIntegrated, 1);
        p_append(parent, child, 0); CFRelease(child);
    }
    if (set_sender) set_sender(parent, touch_sender());
    send_event(parent);
}
static void flush_hand(void) { if (gHandN) send_hand(gHand, gHandN); gHandN = 0; }

void moc_hid_touch_full(int phase, int finger, double px, double py, double pressure, double twist) {
    FingerChange c = {phase, finger, px, py, pressure, twist}, *w = NULL;                     // w: what the open hand already says about this finger
    pthread_mutex_lock(&gTouchLock);
    for (int i = 0; i < gHandN; i++) if (gHand[i].finger == finger) w = &gHand[i];
    if (phase == 2 && finger >= 0 && finger < 32 && !gHeld[finger].on && !w) { pthread_mutex_unlock(&gTouchLock); return; }      // lifted already
    if (!gHandOpen) send_hand(&c, 1);
    else if (w && w->phase == 0 && phase == 2) *w = gHand[--gHandN];                          // down and up within one event: nothing happened
    else if (w && w->phase != 2 && phase != 0) { if (!w->phase) c.phase = 0; *w = c; }      // only where the finger is at the end counts
    else {
        if (w || gHandN == 32) flush_hand();
        gHand[gHandN++] = c;
    }
    pthread_mutex_unlock(&gTouchLock);
}
// touch.hand_begin / hand_end: changes made in between leave as one event.
void moc_hid_hand(int open) {
    pthread_mutex_lock(&gTouchLock);
    if (!open) flush_hand();
    gHandOpen = open;
    pthread_mutex_unlock(&gTouchLock);
}
void moc_hid_touch_accuracy(double value) { gAccuracy = value; }
void moc_hid_touch_mode(int mode) { gMode = mode; }
// End of a script: no finger stays on the glass, whoever put it there.
void moc_hid_release_touches(void) {
    FingerChange c[32]; int n = 0;
    pthread_mutex_lock(&gTouchLock);
    flush_hand(); gHandOpen = 0; gAccuracy = ACCURACY; gMode = 0;
    for (int i = 0; i < 32; i++) if (gHeld[i].on) c[n++] = (FingerChange){2, i, gHeld[i].x, gHeld[i].y, 0, -1};
    if (n) send_hand(c, n);
    pthread_mutex_unlock(&gTouchLock);
}
// 1: an event with this time stamp was sent by this file.
int moc_hid_is_ours(uint64_t stamp) { for (int i = 0; i < REMEMBERED; i++) if (gSent[i] == stamp) return 1; return 0; }

// 1 nếu client HID resolve được (cần entitlement được ký); engine dùng để báo lỗi thay vì im lặng.
int moc_hid_available(void) { return resolve(); }
// 1 tên phím hỗ trợ · 0 không hỗ trợ · -1 không tạo được sự kiện bàn phím.
// Tên phím -> (page, usage) chuẩn (để engine theo dõi phím đang giữ theo DANH TÍNH vật lý, không theo chuỗi).
int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage) {
    uint32_t p = 0, u = 0;
    if (!name || !page || !usage || !key_usage(name, &p, &u)) return 0;
    *page = p; *usage = u; return 1;
}

int moc_hid_key_known(const char *name) {
    uint32_t page = 0, usage = 0;
    if (!name || !key_usage(name, &page, &usage)) return 0;
    return (resolve() && p_keyboard) ? 1 : -1;
}

// 0 = đã gửi · 1 = tạo sự kiện lỗi (không gửi gì).
static int kb_event(uint32_t page, uint32_t usage, int down) {
    uint64_t ts = mach_absolute_time();
    IOHIDEventRef ev = p_keyboard(kCFAllocatorDefault, ts, page, usage, down ? 1 : 0, 0);
    if (!ev) return 1;
    gSent[gSentN++ % REMEMBERED] = ts;
    send_event(ev);
    return 0;
}
// Phím tạm (send_text/paste) đã nhấn mà KHÔNG nhả được sau 2 lần -> ghi lại để nhả lại sau
// (lần gõ/dán kế tiếp và khi script kết thúc: moc_hid_release_stuck). Tối đa 8.
static struct { uint32_t page, usage; } gStuck[8];
static int gStuckN = 0;
static void stuck_add(uint32_t page, uint32_t usage) {
    for (int i = 0; i < gStuckN; i++) if (gStuck[i].page == page && gStuck[i].usage == usage) return;
    if (gStuckN < 8) { gStuck[gStuckN].page = page; gStuck[gStuckN].usage = usage; gStuckN++; }
}
// Nhả phím đã nhấn: thử lại 1 lần nếu tạo sự kiện lỗi. 0 = đã nhả; 1 = vẫn kẹt (đã ghi vào gStuck).
static int kb_release(uint32_t page, uint32_t usage) {
    if (kb_event(page, usage, 0) == 0) return 0;
    if (kb_event(page, usage, 0) == 0) return 0;
    stuck_add(page, usage);
    return 1;
}
// Thử nhả lại các phím tạm còn kẹt. Trả số phím VẪN kẹt.
int moc_hid_release_stuck(void) {
    if (!gStuckN || !resolve() || !p_keyboard) return gStuckN;
    int j = 0;
    for (int i = 0; i < gStuckN; i++)
        if (kb_event(gStuck[i].page, gStuck[i].usage, 0) != 0) gStuck[j++] = gStuck[i];
    gStuckN = j;
    return j;
}
// Bảng ASCII -> usage cho engine kiểm xung đột với phím script đang giữ (key.down) TRƯỚC khi gõ.
int moc_hid_ascii_usage(unsigned char c, unsigned *usage, int *shift) {
    uint32_t u = 0; int sh = 0;
    if (!usage || !shift || !ascii_usage(c, &u, &sh)) return 0;
    *usage = u; *shift = sh; return 1;
}
// 0 OK · 1 HID/bàn phím không khả dụng · 2 có ký tự ngoài ASCII hỗ trợ (KHÔNG gõ gì — tránh gõ dở rồi báo xong).
// Phím bổ trợ (trang 0x07, usage 0xE0..0xE7) đang giữ qua key.down — bit i = usage 0xE0+i.
static unsigned gModsHeld = 0;

// 0 = đã gõ · 1 = HID chưa khả dụng · 4 = gửi sự kiện lỗi giữa chừng (đã nhả mọi phím vừa nhấn) · 5 = lỗi VÀ còn phím
// chưa nhả được (ghi lại, nhả lại sau) · 2 = có ký tự ngoài bảng ASCII in được · 3 = đang giữ phím bổ trợ (Shift/Ctrl/Alt/Cmd qua key.down) — từ chối để không đổi trạng thái phím
// script đang giữ.
int moc_hid_send_text(const char *utf8) { return moc_hid_type(utf8, 0); }
// shift_ms: giữ Shift thêm bấy nhiêu ms trước khi nhấn và sau khi nhả phím chữ (trần 1000).
int moc_hid_type(const char *utf8, int shift_ms) {
    if (!utf8 || !resolve() || !p_keyboard) return 1;
    if (gModsHeld) return 3;
    if (moc_hid_release_stuck()) return 5;                    // còn phím tạm kẹt -> không gõ thêm
    uint32_t u; int sh;
    for (const unsigned char *s = (const unsigned char *)utf8; *s; s++)
        if (!ascii_usage(*s, &u, &sh)) return 2;
    for (const unsigned char *s = (const unsigned char *)utf8; *s; s++) {
        ascii_usage(*s, &u, &sh);
        if (sh && kb_event(0x07, 0xE1, 1)) return 4;           // Shift chưa nhấn -> không còn gì phải nhả
        if (sh && shift_ms > 0) usleep((useconds_t)(shift_ms > 1000 ? 1000 : shift_ms) * 1000);
        int bad = kb_event(0x07, u, 1);
        if (!bad) bad = kb_release(0x07, u);
        if (sh && shift_ms > 0) usleep((useconds_t)(shift_ms > 1000 ? 1000 : shift_ms) * 1000);
        if (sh && kb_release(0x07, 0xE1)) bad = 1;
        if (bad) return gStuckN ? 5 : 4;
        usleep(8000);                                          // cho ô nhập kịp xử lý
    }
    return 0;
}

// Dán (Cmd+V) — dùng cho sys.input_text với chữ ngoài ASCII (gốc: "dán qua clipboard"). Thao tác native NGẮN,
// KHÔNG nhường lượt (không sleep giữa chừng) nên task bị kill không thể để kẹt phím; luôn nhả phím đã nhấn.
// dry_run = 1: chỉ kiểm điều kiện (để không đổi clipboard khi sẽ không dán được).
// 0 = đã dán · 1 = HID chưa khả dụng · 4 = gửi lỗi (đã nhả) · 5 = lỗi và còn phím chưa nhả được (nhả lại sau)
// · 3 = đang giữ phím bổ trợ (Cmd+Shift+V khác nghĩa).
int moc_hid_paste(int dry_run) {
    if (!resolve() || !p_keyboard) return 1;
    if (gModsHeld) return 3;
    if (moc_hid_release_stuck()) return 5;
    if (dry_run) return 0;
    if (kb_event(0x07, 0xE3, 1)) return 4;                    // Left GUI (Cmd) chưa nhấn -> không gì phải nhả
    // Seen on iOS 15.8: four events in the same instant are not taken for the shortcut, the application never pastes.
    struct timespec gap = {0, 15000000};
    nanosleep(&gap, NULL);
    int bad = kb_event(0x07, 0x19, 1);                         // 'v'
    nanosleep(&gap, NULL);
    if (!bad) bad = kb_release(0x07, 0x19);
    nanosleep(&gap, NULL);
    if (kb_release(0x07, 0xE3)) bad = 1;
    return bad ? (gStuckN ? 5 : 4) : 0;
}

// Text of an input method: a Unicode event, which the text field with the cursor inserts. 0 = sent, 1 = not available, 2 = not UTF-8.
int moc_hid_unicode(const char *utf8) {
    enum { UTF16_LITTLE = 1, PART = 200 };
    IOHIDEventRef (*create)(CFAllocatorRef, uint64_t, const uint8_t *, uint32_t, uint32_t, IOOptionBits) =
        (IOHIDEventRef (*)(CFAllocatorRef, uint64_t, const uint8_t *, uint32_t, uint32_t, IOOptionBits))dlsym(RTLD_DEFAULT, "IOHIDEventCreateUnicodeEvent");
    if (!utf8 || !create || !resolve()) return 1;
    const unsigned char *s = (const unsigned char *)utf8;
    while (*s) {
        uint8_t b[PART + 4]; uint32_t n = 0;
        while (*s && n < PART) {
            uint32_t c = *s++; int more = c < 0x80 ? 0 : c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : c >= 0xC0 ? 1 : -1;
            if (more < 0) return 2;
            if (more) c &= 0x3Fu >> more;
            for (; more; more--) { if ((*s & 0xC0) != 0x80) return 2; c = c << 6 | (*s++ & 0x3F); }
            uint16_t u[2]; int k = 1; u[0] = (uint16_t)c;
            if (c > 0xFFFF) { c -= 0x10000; u[0] = (uint16_t)(0xD800 + (c >> 10)); u[1] = (uint16_t)(0xDC00 + (c & 0x3FF)); k = 2; }
            for (int i = 0; i < k; i++) { b[n++] = (uint8_t)u[i]; b[n++] = (uint8_t)(u[i] >> 8); }
        }
        IOHIDEventRef e = create(kCFAllocatorDefault, mach_absolute_time(), b, n, UTF16_LITTLE, 0);
        if (!e) return 1;
        send_event(e);
    }
    return 0;
}

// 0 = đã gửi · 1 = không gửi được (HID chưa khả dụng / tên không rõ / tạo sự kiện lỗi).
int moc_hid_key2(const char *name, int down) {
    if (!name || !resolve() || !p_keyboard) return 1;
    uint32_t page = 0, usage = 0;
    if (!key_usage(name, &page, &usage)) return 1;   // tên phím không rõ -> không giả thành công
    if (kb_event(page, usage, down)) return 1;
    // Cập nhật trạng thái phím bổ trợ CHỈ sau khi đã gửi sự kiện (tạo sự kiện lỗi -> giữ nguyên trạng thái).
    if (page == 0x07 && usage >= 0xE0 && usage <= 0xE7) {
        unsigned bit = 1u << (usage - 0xE0);
        if (down) gModsHeld |= bit; else gModsHeld &= ~bit;
    }
    return 0;
}

void moc_hid_key(const char *name, int down) { (void)moc_hid_key2(name, down); }

/* Volume buttons: events of the consumer page, read with com.apple.private.hid.client.event-monitor. A client of its own: `gClient` only sends. */
typedef void (*fn_event_cb)(void *target, void *refcon, void *service, IOHIDEventRef event);
typedef void (*fn_register)(IOHIDEventSystemClientRef, fn_event_cb, void *target, void *refcon);
typedef void (*fn_schedule)(IOHIDEventSystemClientRef, CFRunLoopRef, CFStringRef);
typedef uint32_t (*fn_event_type)(IOHIDEventRef);
typedef uint64_t (*fn_event_stamp)(IOHIDEventRef);
typedef CFIndex (*fn_event_value)(IOHIDEventRef, uint32_t);
enum { kEventKeyboard = 3, kKeyboardPage = 3 << 16, kKeyboardUsage = 3 << 16 | 1, kKeyboardDown = 3 << 16 | 2 };
static void (*_Atomic volume_changed)(int usage, int down);
static fn_event_type p_type;
static fn_event_stamp p_stamp;
static fn_event_value p_value;
static fn_register p_register, p_unregister;
static fn_schedule p_schedule, p_unschedule;
static void volume_event(void *target, void *refcon, void *service, IOHIDEventRef e) {
    (void)target; (void)refcon; (void)service;
    void (*changed)(int, int) = volume_changed;
    if (!changed || p_type(e) != kEventKeyboard || p_value(e, kKeyboardPage) != 0x0C) return;
    int usage = (int)p_value(e, kKeyboardUsage);
    if (p_stamp && moc_hid_is_ours(p_stamp(e))) return;                 // key.press("VOLUMEUP") of the script, not the user
    if (usage == 0xE9 || usage == 0xEA) changed(usage, p_value(e, kKeyboardDown) != 0);
}
/* The client is told about every event of the device, each move of a finger in any application included: not on the main thread, where that would be work in the middle of scrolling, and not while
   nobody wants to know, because every one wakes this process up. */
typedef struct { IOHIDEventSystemClientRef client; CFRunLoopRef loop; CFRunLoopSourceRef end; } Watcher;
static Watcher *watcher; static pthread_mutex_t volume_lock = PTHREAD_MUTEX_INITIALIZER;
static void volume_end(void *info) { (void)info; CFRunLoopStop(CFRunLoopGetCurrent()); }
static void *volume_loop(void *p) {
    Watcher *w = p; CFRunLoopRef loop = CFRunLoopGetCurrent();
    CFRunLoopAddSource(loop, w->end, kCFRunLoopDefaultMode);          // signalled before the loop runs: seen as soon as it does
    pthread_mutex_lock(&volume_lock); w->loop = loop; pthread_mutex_unlock(&volume_lock);
    p_schedule(w->client, loop, kCFRunLoopDefaultMode);
    p_register(w->client, volume_event, 0, 0);
    CFRunLoopRun();
    if (p_unregister) p_unregister(w->client, volume_event, 0, 0);
    if (p_unschedule) p_unschedule(w->client, loop, kCFRunLoopDefaultMode);
    pthread_mutex_lock(&volume_lock); pthread_mutex_unlock(&volume_lock);      // whoever has ended it is done with it
    CFRelease(w->client); CFRelease(w->end); free(w);
    return NULL;
}
/* See SystemControl.h. */
int moc_hid_may_listen(void) { return moc_signed_with("com.apple.private.hid.client.event-monitor") != 0 || moc_signed_with(SEND_RIGHT) != 0; }
static int volume_start(void) {
    if (!moc_hid_may_listen()) return 1;
    fn_client_create make = (fn_client_create)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCreate");
    p_register = (fn_register)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientRegisterEventCallback"); p_unregister = (fn_register)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientUnregisterEventCallback");
    p_schedule = (fn_schedule)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientScheduleWithRunLoop"); p_unschedule = (fn_schedule)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientUnscheduleWithRunLoop");
    p_type = (fn_event_type)dlsym(RTLD_DEFAULT, "IOHIDEventGetType"); p_stamp = (fn_event_stamp)dlsym(RTLD_DEFAULT, "IOHIDEventGetTimeStamp");
    p_value = (fn_event_value)dlsym(RTLD_DEFAULT, "IOHIDEventGetIntegerValue");
    Watcher *w = make && p_register && p_schedule && p_type && p_value ? calloc(1, sizeof *w) : NULL;
    if (!w) return 1;
    CFRunLoopSourceContext c = {0}; c.perform = volume_end;
    w->client = make(kCFAllocatorDefault); w->end = CFRunLoopSourceCreate(kCFAllocatorDefault, 0, &c);
    pthread_t thread;
    if (w->client && w->end && !pthread_create(&thread, NULL, volume_loop, w)) { pthread_detach(thread); watcher = w; return 0; }
    if (w->client) CFRelease(w->client);
    if (w->end) CFRelease(w->end);
    free(w); return 1;
}
/* Any thread. */
int moc_hid_watch_volume(void (*changed)(int usage, int down)) {
    int bad = 0;
    pthread_mutex_lock(&volume_lock);
    volume_changed = changed;
    if (changed && !watcher) { bad = volume_start(); if (bad) volume_changed = 0; }
    else if (!changed && watcher) {
        CFRunLoopSourceSignal(watcher->end);
        if (watcher->loop) CFRunLoopWakeUp(watcher->loop);
        watcher = NULL;                                                 // its thread frees it
    }
    pthread_mutex_unlock(&volume_lock);
    return bad;
}

#else
// Không phải iOS: để stub test (tests/auto.c) cung cấp moc_hid_*.
typedef int moc_hid_translation_unit_placeholder;
#endif
