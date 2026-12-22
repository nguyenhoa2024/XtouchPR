#include "Bridge.h"
#include "SystemControl.h"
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
#include <string.h>
#include <unistd.h>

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

void moc_hid_touch_force(int phase, int finger, double px, double py, double pressure);
int moc_hid_type(const char *utf8, int shift_ms);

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

// Ký tự ASCII -> phím trên bàn phím US (page 0x07); *shift = 1: cần giữ Shift.
static int ascii_usage(unsigned char c, uint32_t *usage, int *shift) {
    *shift = 0;
    if (c >= 'a' && c <= 'z') { *usage = 0x04 + (uint32_t)(c - 'a'); return 1; }
    if (c >= 'A' && c <= 'Z') { *usage = 0x04 + (uint32_t)(c - 'A'); *shift = 1; return 1; }
    if (c >= '1' && c <= '9') { *usage = 0x1E + (uint32_t)(c - '1'); return 1; }
    if (c == '0') { *usage = 0x27; return 1; }
    static const char shifted_digits[] = "!@#$%^&*()";       // Shift + 1..9,0 (bố cục US)
    for (int i = 0; shifted_digits[i]; i++)
        if (c == (unsigned char)shifted_digits[i]) { *usage = 0x1E + (uint32_t)i; *shift = 1; return 1; }
    static const struct { char c; uint8_t u, s; } m[] = {
        {'\n',0x28,0},{'\r',0x28,0},{'\b',0x2A,0},{'\t',0x2B,0},{' ',0x2C,0},
        {'-',0x2D,0},{'_',0x2D,1},{'=',0x2E,0},{'+',0x2E,1},
        {'[',0x2F,0},{'{',0x2F,1},{']',0x30,0},{'}',0x30,1},
        {'\\',0x31,0},{'|',0x31,1},{';',0x33,0},{':',0x33,1},
        {'\'',0x34,0},{'"',0x34,1},{'`',0x35,0},{'~',0x35,1},
        {',',0x36,0},{'<',0x36,1},{'.',0x37,0},{'>',0x37,1},
        {'/',0x38,0},{'?',0x38,1},
    };
    for (size_t i = 0; i < sizeof(m)/sizeof(m[0]); i++)
        if (c == (unsigned char)m[i].c) { *usage = m[i].u; *shift = m[i].s; return 1; }
    return 0;
}

// Tên phím -> (usage page, usage). Nút cứng dùng Consumer page (0x0C); bàn phím page 0x07.
// Tên GỐC XXTouch: HOMEBUTTON / VOLUMEUP / VOLUMEDOWN / LOCK; dạng số "#page:usage" (key.press(0x0C, 64)).
static int key_usage(const char *name, uint32_t *page, uint32_t *usage) {
    if (name[0] == '#') {
        unsigned pg = 0, us = 0; char tail = 0;
        if (sscanf(name + 1, "%u:%u%c", &pg, &us, &tail) != 2 || pg > 0xFFFF || us > 0xFFFF) return 0;
        *page = pg; *usage = us; return 1;
    }
    if (strlen(name) == 1) {                       // chữ/số đơn trên bàn phím (page 0x07)
        char c = name[0];
        if (c >= 'a' && c <= 'z') c = (char)(c - 32);
        if (c >= 'A' && c <= 'Z') { *page = 0x07; *usage = 0x04 + (uint32_t)(c - 'A'); return 1; }
        if (c >= '1' && c <= '9') { *page = 0x07; *usage = 0x1E + (uint32_t)(c - '1'); return 1; }
        if (c == '0') { *page = 0x07; *usage = 0x27; return 1; }
        int sh = 0;                                // dấu gõ không cần Shift: "[" " " "-" …
        if (ascii_usage((unsigned char)c, usage, &sh) && !sh) { *page = 0x07; return 1; }
    }
    if ((name[0] == 'F' || name[0] == 'f') && name[1] >= '1' && name[1] <= '9') {   // F1..F12
        int n = name[1] - '0'; const char *e = name + 2;
        if (n == 1 && *e >= '0' && *e <= '2') { n = 10 + (*e - '0'); e++; }
        if (!*e) { *page = 0x07; *usage = 0x39 + (uint32_t)n; return 1; }
    }
    struct { const char *n; uint32_t p, u; } map[] = {
        {"HOMEBUTTON",  0x0C, 0x40},
        {"VOLUMEUP",    0x0C, 0xE9},
        {"VOLUMEDOWN",  0x0C, 0xEA},
        {"RETURN",      0x07, 0x28},
        {"ENTER",       0x07, 0x28},
        {"ESCAPE",      0x07, 0x29},
        {"BACKSPACE",   0x07, 0x2A},
        {"TAB",         0x07, 0x2B},
        {"SPACE",       0x07, 0x2C},
        {"RIGHT",       0x07, 0x4F},
        {"LEFT",        0x07, 0x50},
        {"DOWN",        0x07, 0x51},
        {"UP",          0x07, 0x52},
        {"HOME",        0x07, 0x4A},               // phím Home của bàn phím, KHÁC nút Home (HOMEBUTTON)
        {"MENU",        0x0C, 0x40},
        {"POWER",       0x0C, 0x30},
        {"LOCK",        0x0C, 0x30},
        {"VOLUME_UP",   0x0C, 0xE9},
        {"VOLUME_DOWN", 0x0C, 0xEA},
        {"MUTE",        0x0C, 0xE2},
        {"PLAY",        0x0C, 0xB0},
        {"PAUSE",       0x07, 0x48},
        {"PLAYPAUSE",   0x0C, 0xCD},
        {"NEXT",        0x0C, 0xB5},
        {"PREV",        0x0C, 0xB6},
        {"SNAPSHOT",    0x0C, 0x65},
        {"HYPHEN",      0x07, 0x2D}, {"EQUAL",        0x07, 0x2E}, {"BRACKETOPEN", 0x07, 0x2F}, {"BRACKETCLOSE", 0x07, 0x30},
        {"BACKSLASH",   0x07, 0x31}, {"SEMICOLON",    0x07, 0x33}, {"QUOTATION",   0x07, 0x34}, {"ACCENT",       0x07, 0x35},
        {"COMMA",       0x07, 0x36}, {"DOT",          0x07, 0x37}, {"SLASH",       0x07, 0x38}, {"CAPSLOCK",     0x07, 0x39},
        {"INSERT",      0x07, 0x49}, {"PAGEUP",       0x07, 0x4B}, {"DELETE",      0x07, 0x4C}, {"END",          0x07, 0x4D},
        {"PAGEDOWN",    0x07, 0x4E}, {"RIGHTARROW",   0x07, 0x4F}, {"LEFTARROW",   0x07, 0x50}, {"DOWNARROW",    0x07, 0x51},
        {"UPARROW",     0x07, 0x52},
        {"LEFTCONTROL", 0x07, 0xE0}, {"LEFTSHIFT",    0x07, 0xE1}, {"LEFTALT",     0x07, 0xE2}, {"LEFTCOMMAND",  0x07, 0xE3},
        {"RIGHTCONTROL",0x07, 0xE4}, {"RIGHTSHIFT",   0x07, 0xE5}, {"RIGHTALT",    0x07, 0xE6}, {"RIGHTCOMMAND", 0x07, 0xE7},
        {"FORWARD",     0x0C, 0xB5}, {"REWIND",       0x0C, 0xB6}, {"FORWARD2",    0x0C, 0xB3}, {"REWIND2",      0x0C, 0xB4},
        {"EJECT",       0x0C, 0xB8}, {"SPOTLIGHT",    0x0C, 0x221}, {"BRIGHTUP",   0x0C, 0x6F}, {"BRIGHTDOWN",   0x0C, 0x70},
        {"SHOW_HIDE_KEYBOARD", 0x0C, 0x1AE},
    };
    for (size_t i = 0; i < sizeof(map)/sizeof(map[0]); i++)
        if (strcasecmp(name, map[i].n) == 0) { *page = map[i].p; *usage = map[i].u; return 1; }
    return 0;
}

void moc_hid_touch(int phase, int finger, double px, double py) { moc_hid_touch_force(phase, finger, px, py, 1.0); }
// pressure: 1.0 = chạm thường; touch:press / touch.move(…, lực) gửi giá trị lớn hơn (chỉ có nghĩa trên máy có 3D Touch).
/* backboardd drops a touch that no touch screen could have sent: every event carries the registry id of the built-in one. */
typedef void (*fn_set_int)(IOHIDEventRef, uint32_t, CFIndex);
typedef void (*fn_set_float)(IOHIDEventRef, uint32_t, IOHIDFloat);
typedef void (*fn_set_sender)(IOHIDEventRef, uint64_t);
enum { kDigitizerEventMask = 11 << 16 | 7, kDigitizerRange = 11 << 16 | 8, kDigitizerTouch = 11 << 16 | 9, kDigitizerMajorRadius = 11 << 16 | 20, kDigitizerMinorRadius = 11 << 16 | 21,
       kDigitizerDisplayIntegrated = 11 << 16 | 25, kEventIsBuiltIn = 4, kTransducerHand = 3, kDigitizerEventIdentity = 0x20 };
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

void moc_hid_touch_force(int phase, int finger, double px, double py, double pressure) {
    double w = 0, h = 0;
    if (moc_host_screen_size(&w, &h) || w <= 0 || h <= 0) return;
    if (!resolve()) return;
    static fn_set_int set_int; static fn_set_float set_float; static fn_set_sender set_sender;
    if (!set_int) {
        set_int = (fn_set_int)dlsym(RTLD_DEFAULT, "IOHIDEventSetIntegerValue");
        set_float = (fn_set_float)dlsym(RTLD_DEFAULT, "IOHIDEventSetFloatValue");
        set_sender = (fn_set_sender)dlsym(RTLD_DEFAULT, "IOHIDEventSetSenderID");
    }

    double nx = px / w, ny = py / h;
    boolean_t touching = (phase != 2);          // 0 = down, 1 = move: touching; 2 = up
    uint32_t  mask = (phase == 1) ? kIOHIDDigitizerEventPosition
                                  : (kIOHIDDigitizerEventTouch | kIOHIDDigitizerEventRange);
    uint64_t  ts = mach_absolute_time();

    // The hand carries the fingers; the position is the finger's.
    IOHIDEventRef parent = p_digit(kCFAllocatorDefault, ts, kTransducerHand, 0, 0, mask, 0,
        nx, ny, 0, 0, 0, touching, touching, 0);
    if (!parent) return;
    if (set_int) {
        set_int(parent, kDigitizerDisplayIntegrated, 1); set_int(parent, kEventIsBuiltIn, 1);
        set_int(parent, kDigitizerEventMask, (CFIndex)(mask | (phase == 1 ? 0 : kDigitizerEventIdentity)));
        set_int(parent, kDigitizerRange, touching); set_int(parent, kDigitizerTouch, touching);
    }

    IOHIDEventRef child = p_finger(kCFAllocatorDefault, ts, (uint32_t)finger, (uint32_t)finger + 1,
        mask, nx, ny, 0, touching ? pressure : 0.0, 0, touching, touching, 0);
    if (child) {
        if (set_float) { set_float(child, kDigitizerMajorRadius, 0.04); set_float(child, kDigitizerMinorRadius, 0.04); }
        if (set_int) set_int(child, kDigitizerDisplayIntegrated, 1);
        p_append(parent, child, 0); CFRelease(child);
    }
    if (set_sender) set_sender(parent, touch_sender());

    p_dispatch(gClient, parent);
    CFRelease(parent);
}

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
    IOHIDEventRef ev = p_keyboard(kCFAllocatorDefault, mach_absolute_time(), page, usage, down ? 1 : 0, 0);
    if (!ev) return 1;
    p_dispatch(gClient, ev); CFRelease(ev);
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
    int bad = kb_event(0x07, 0x19, 1);                         // 'v'
    if (!bad) bad = kb_release(0x07, 0x19);
    if (kb_release(0x07, 0xE3)) bad = 1;
    return bad ? (gStuckN ? 5 : 4) : 0;
}

// 0 = đã gửi · 1 = không gửi được (HID chưa khả dụng / tên không rõ / tạo sự kiện lỗi).
int moc_hid_key2(const char *name, int down) {
    if (!name || !resolve() || !p_keyboard) return 1;
    uint32_t page = 0, usage = 0;
    if (!key_usage(name, &page, &usage)) return 1;   // tên phím không rõ -> không giả thành công
    IOHIDEventRef ev = p_keyboard(kCFAllocatorDefault, mach_absolute_time(),
                                  page, usage, down ? 1 : 0, 0);
    if (!ev) return 1;
    p_dispatch(gClient, ev);
    CFRelease(ev);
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
typedef CFIndex (*fn_event_value)(IOHIDEventRef, uint32_t);
enum { kEventKeyboard = 3, kKeyboardPage = 3 << 16, kKeyboardUsage = 3 << 16 | 1, kKeyboardDown = 3 << 16 | 2 };
static void (*volume_changed)(int usage, int down);
static fn_event_type p_type;
static fn_event_value p_value;
static void volume_event(void *target, void *refcon, void *service, IOHIDEventRef e) {
    (void)target; (void)refcon; (void)service;
    if (!volume_changed || p_type(e) != kEventKeyboard || p_value(e, kKeyboardPage) != 0x0C) return;
    int usage = (int)p_value(e, kKeyboardUsage);
    if (usage == 0xE9 || usage == 0xEA) volume_changed(usage, p_value(e, kKeyboardDown) != 0);
}
int moc_hid_watch_volume(void (*changed)(int usage, int down)) {
    static IOHIDEventSystemClientRef watcher;
    volume_changed = changed;
    if (!changed || watcher) return 0;
    fn_client_create make = (fn_client_create)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientCreate");
    fn_register reg = (fn_register)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientRegisterEventCallback");
    fn_schedule sched = (fn_schedule)dlsym(RTLD_DEFAULT, "IOHIDEventSystemClientScheduleWithRunLoop");
    p_type = (fn_event_type)dlsym(RTLD_DEFAULT, "IOHIDEventGetType");
    p_value = (fn_event_value)dlsym(RTLD_DEFAULT, "IOHIDEventGetIntegerValue");
    if (!make || !reg || !sched || !p_type || !p_value || !(watcher = make(kCFAllocatorDefault))) { volume_changed = 0; return 1; }
    sched(watcher, CFRunLoopGetMain(), kCFRunLoopDefaultMode);
    reg(watcher, volume_event, 0, 0);
    return 0;
}

#else
// Không phải iOS: để stub test (tests/auto.c) cung cấp moc_hid_*.
typedef int moc_hid_translation_unit_placeholder;
#endif
