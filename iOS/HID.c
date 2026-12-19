#include "Bridge.h"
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
static int gResolved;

static int resolve(void) {
    if (gResolved) return gClient != 0;
    gResolved = 1;
    p_create   = (fn_client_create)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCreate");
    p_digit    = (fn_digitizer)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerEvent");
    p_finger   = (fn_finger)dlsym(RTLD_DEFAULT, "IOHIDEventCreateDigitizerFingerEvent");
    p_append   = (fn_append)dlsym(RTLD_DEFAULT, "IOHIDEventAppendEvent");
    p_dispatch = (fn_dispatch)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientDispatchEvent");
    p_keyboard = (fn_keyboard)dlsym(RTLD_DEFAULT, "IOHIDEventCreateKeyboardEvent");
    if (!p_create || !p_digit || !p_finger || !p_append || !p_dispatch) return 0;
    gClient = p_create(kCFAllocatorDefault);
    return gClient != 0;
}

// Tên phím -> (usage page, usage). Nút cứng dùng Consumer page (0x0C).
static int key_usage(const char *name, uint32_t *page, uint32_t *usage) {
    struct { const char *n; uint32_t p, u; } map[] = {
        {"HOME",        0x0C, 0x40},
        {"MENU",        0x0C, 0x40},
        {"POWER",       0x0C, 0x30},
        {"LOCK",        0x0C, 0x30},
        {"VOLUME_UP",   0x0C, 0xE9},
        {"VOLUME_DOWN", 0x0C, 0xEA},
        {"MUTE",        0x0C, 0xE2},
        {"PLAY",        0x0C, 0xB0},
        {"PAUSE",       0x0C, 0xB1},
        {"PLAYPAUSE",   0x0C, 0xCD},
        {"NEXT",        0x0C, 0xB5},
        {"PREV",        0x0C, 0xB6},
        {"SNAPSHOT",    0x0C, 0x65},
    };
    for (size_t i = 0; i < sizeof(map)/sizeof(map[0]); i++)
        if (strcasecmp(name, map[i].n) == 0) { *page = map[i].p; *usage = map[i].u; return 1; }
    return 0;
}

void moc_hid_touch(int phase, int finger, double px, double py) {
    double w = 0, h = 0;
    if (moc_host_screen_size(&w, &h) || w <= 0 || h <= 0) return;
    if (!resolve()) return;

    double nx = px / w, ny = py / h;
    boolean_t touching = (phase != 2);          // 0=down,1=move => chạm; 2=up => nhả
    uint32_t  mask = (phase == 1) ? kIOHIDDigitizerEventPosition
                                  : (kIOHIDDigitizerEventTouch | kIOHIDDigitizerEventRange);
    uint64_t  ts = mach_absolute_time();

    IOHIDEventRef parent = p_digit(kCFAllocatorDefault, ts, 2 /*finger*/, 1, 1, mask, 0,
        nx, ny, 0, touching ? 1.0 : 0.0, 0, touching, touching, 0);
    if (!parent) return;

    IOHIDEventRef child = p_finger(kCFAllocatorDefault, ts, (uint32_t)finger, (uint32_t)finger,
        mask, nx, ny, 0, touching ? 1.0 : 0.0, 0, touching, touching, 0);
    if (child) { p_append(parent, child, 0); CFRelease(child); }

    p_dispatch(gClient, parent);
    CFRelease(parent);
}

void moc_hid_key(const char *name, int down) {
    if (!name || !resolve() || !p_keyboard) return;
    uint32_t page = 0, usage = 0;
    if (!key_usage(name, &page, &usage)) return;   // tên phím không rõ -> bỏ qua, không giả thành công
    IOHIDEventRef ev = p_keyboard(kCFAllocatorDefault, mach_absolute_time(),
                                  page, usage, down ? 1 : 0, 0);
    if (!ev) return;
    p_dispatch(gClient, ev);
    CFRelease(ev);
}

#else
// Không phải iOS: để stub test (.ai/tests/auto.c) cung cấp moc_hid_*.
typedef int moc_hid_translation_unit_placeholder;
#endif
