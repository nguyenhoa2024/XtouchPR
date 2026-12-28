/* hidlogic.c — test LOGIC của iOS/HID.c trên Linux: biên dịch nhánh iOS với header giả lập
 * (tests/fakeios/) và cung cấp hàm IOHID GIẢ (dlsym tìm thấy nhờ -rdynamic) ghi lại sự kiện.
 * Kiểm: chuẩn hoá toạ độ chạm, tên phím gốc (HOMEBUTTON/VOLUMEUP/...), dạng số "#page:usage",
 * key_known, send_text ASCII + Shift, từ chối ký tự ngoài bảng mà KHÔNG gõ dở.
 * KHÔNG chứng minh hành vi trên iPhone (IOKit thật + entitlement) — chỉ logic ánh xạ. */
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>
#include <stdatomic.h>
#include <pthread.h>
#include <unistd.h>

typedef const void *CFAllocatorRef;
typedef const void *CFTypeRef;
typedef int boolean_t;
CFAllocatorRef kCFAllocatorDefault = 0;
uint64_t mach_absolute_time(void){ return 1; }

int moc_hid_available(void);
static int signed_right = -1;                                       /* what iOS/LocationSim.c would answer */
int moc_signed_with(const char *entitlement){ return strcmp(entitlement, "com.apple.private.hid.client.event-dispatch") ? 0 : signed_right; }
void moc_hid_prepare(void);
int moc_hid_key_known(const char *name);
int moc_hid_send_text(const char *utf8);
void moc_hid_key(const char *name, int down);
int moc_hid_key2(const char *name, int down);
int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage);
int moc_hid_paste(int dry_run);
int moc_hid_release_stuck(void);
int moc_hid_ascii_usage(unsigned char c, unsigned *usage, int *shift);
void moc_hid_touch(int phase, int finger, double px, double py);
void moc_hid_touch_full(int phase, int finger, double px, double py, double pressure, double twist); void moc_hid_touch_mode(int mode);
void moc_hid_hand(int open); void moc_hid_release_touches(void); int moc_hid_is_ours(uint64_t stamp); int moc_hid_unicode(const char *utf8);

static char rec[16384];
static void add(const char *s){ size_t l=strlen(rec); snprintf(rec+l, sizeof rec - l, "%s", s); }
static int fails = 0;
#define CHECK(c,m) do{ if(!(c)){ fprintf(stderr,"FAIL: %s\n",m); fails++; } }while(0)

struct ev { char d[96]; };
static struct ev pool[4096]; static int npool = 0;
static void *mk(const char *s){ if(npool >= 4096) return NULL; snprintf(pool[npool].d, sizeof pool[npool].d, "%s", s); return &pool[npool++]; }
static atomic_int released; void CFRelease(CFTypeRef p){ released += p != NULL; }

int moc_host_screen_size(double *w, double *h){ *w = 750; *h = 1334; return 0; }

static double pressure_sent, twist_sent;                                       /* of the last finger */
static atomic_int clients; void *IOHIDEventSystemClientCreate(CFAllocatorRef a){ (void)a; static int c; usleep(100000); clients++; return &c; }
void *IOHIDEventCreateDigitizerEvent(CFAllocatorRef a, uint64_t t, uint32_t tt, uint32_t idx, uint32_t id,
    uint32_t mask, uint32_t bm, double x, double y, double z, double p, double tw, boolean_t r, boolean_t to, uint32_t o){
    (void)a;(void)t;(void)tt;(void)idx;(void)id;(void)bm;(void)z;(void)p;(void)tw;(void)r;(void)o;
    char b[96]; snprintf(b,sizeof b,"D m%u %.3f,%.3f t%d", mask, x, y, to); return mk(b); }
void *IOHIDEventCreateDigitizerFingerEvent(CFAllocatorRef a, uint64_t t, uint32_t idx, uint32_t id, uint32_t mask,
    double x, double y, double z, double p, double tw, boolean_t r, boolean_t to, uint32_t o){
    (void)a;(void)t;(void)id;(void)z;(void)r;(void)o; pressure_sent = p; twist_sent = tw;
    char b[96]; snprintf(b,sizeof b,"F%u m%u %.3f,%.3f t%d", idx, mask, x, y, to); return mk(b); }
void IOHIDEventAppendEvent(void *parent, void *child, uint32_t o){ (void)parent;(void)o; add("+"); add(((struct ev*)child)->d); add("\n"); }
void IOHIDEventSystemClientDispatchEvent(void *c, void *e){ (void)c; add("> "); add(((struct ev*)e)->d); add("\n"); }
static int g_kb_fail = 0;   /* giả lập tạo sự kiện bàn phím thất bại */
static int g_kb_fail_at = 0; /* >0: lần tạo sự kiện thứ N (đếm ngược) thất bại */
static int g_kb_fail_more = 0; /* số lần thất bại LIÊN TIẾP thêm sau lần thứ N */
void *IOHIDEventCreateKeyboardEvent(CFAllocatorRef a, uint64_t t, uint32_t page, uint32_t usage, boolean_t down, uint32_t o){
    (void)a;(void)t;(void)o; if(g_kb_fail) return NULL;
    if(g_kb_fail_more > 0 && g_kb_fail_at == 0){ g_kb_fail_more--; return NULL; }
    if(g_kb_fail_at > 0 && --g_kb_fail_at == 0) return NULL;
    char b[64]; snprintf(b,sizeof b,"K %X:%X %d", page, usage, down); return mk(b); }

void *IOHIDEventCreateUnicodeEvent(CFAllocatorRef a, uint64_t t, const uint8_t *b, uint32_t n, uint32_t encoding, uint32_t o){
    (void)a;(void)t;(void)o; char s[96]; int l = snprintf(s, sizeof s, "U%u", encoding); for(uint32_t i = 0; i < n && l < 90; i++) l += snprintf(s + l, sizeof s - (size_t)l, " %02X", b[i]); return mk(s); }

/* touch sender: two services, the second is the touch screen with registry id 0x1000004A2 */
static const int64_t registry[2] = {77, 0x1000004A2LL}; static const void *service_list[2] = {&registry[0], &registry[1]};
const void *IOHIDEventSystemClientCopyServices(void *c){ (void)c; return service_list; }
unsigned char IOHIDServiceClientConformsTo(const void *s, uint32_t page, uint32_t usage){ return s == &registry[1] && page == 0x0D && usage == 4; }
const void *IOHIDServiceClientGetRegistryID(const void *s){ return s; }
long CFArrayGetCount(const void *a){ (void)a; return 2; } const void *CFArrayGetValueAtIndex(const void *a, long i){ return ((const void *const *)a)[i]; }
unsigned char CFNumberGetValue(const void *n, int t, void *out){ (void)t; *(int64_t*)out = *(const int64_t*)n; return 1; }
static uint64_t sent_by; static int integrated;
void IOHIDEventSetSenderID(void *e, uint64_t id){ (void)e; sent_by = id; }
void IOHIDEventSetIntegerValue(void *e, uint32_t field, long v){ (void)e; if(field == (11u << 16 | 25)) integrated += v == 1; }
void IOHIDEventSetFloatValue(void *e, uint32_t field, double v){ (void)e; (void)field; (void)v; }
/* volume watcher: a fake keyboard event is {type, page, usage, down} */
const void *kCFRunLoopDefaultMode = "mode"; void *CFRunLoopGetMain(void){ return (void*)1; }
static pthread_t main_thread; static atomic_int looping; void *CFRunLoopGetCurrent(void){ return pthread_equal(pthread_self(), main_thread) ? (void*)1 : (void*)2; } static atomic_int asked, left; static void (*perform)(void *);
typedef struct { long version; void *info, *others[7]; void (*perform)(void *); } SourceContext;      /* as CFRunLoopSourceContext */
void *CFRunLoopSourceCreate(const void *a, long o, SourceContext *c){ static int s; (void)a; (void)o; perform = c->perform; return &s; } void CFRunLoopAddSource(void *l, void *s, const void *m){ (void)l; (void)s; (void)m; }
void CFRunLoopSourceSignal(void *s){ (void)s; asked = 1; } void CFRunLoopWakeUp(void *l){ (void)l; } void CFRunLoopStop(void *l){ (void)l; left = 1; }
void CFRunLoopRun(void){ looping = 1; left = 0; while(!left){ if(asked){ asked = 0; perform(NULL); } else usleep(500); } looping = 0; }
static void (*seen_cb)(void*,void*,void*,void*); static atomic_int scheduled; static char volume[64];
void IOHIDEventSystemClientRegisterEventCallback(void *c, void (*cb)(void*,void*,void*,void*), void *t, void *r){ (void)c;(void)t;(void)r; seen_cb = cb; }
void IOHIDEventSystemClientScheduleWithRunLoop(void *c, void *loop, const void *mode){ (void)c; scheduled += loop == (void*)2 && mode == kCFRunLoopDefaultMode; }
void IOHIDEventSystemClientUnregisterEventCallback(void *c, void (*cb)(void*,void*,void*,void*), void *t, void *r){ (void)c;(void)t;(void)r; if(cb == seen_cb) seen_cb = 0; }
void IOHIDEventSystemClientUnscheduleWithRunLoop(void *c, void *loop, const void *mode){ (void)c; scheduled -= loop == (void*)2 && mode == kCFRunLoopDefaultMode; }
uint32_t IOHIDEventGetType(void *e){ return (uint32_t)((int*)e)[0]; }
long IOHIDEventGetIntegerValue(void *e, uint32_t field){ return ((int*)e)[1 + (field & 0xffff)]; }
static uint64_t event_stamp = 77; uint64_t IOHIDEventGetTimeStamp(void *e){ (void)e; return event_stamp; }            /* mach_absolute_time() of this test is 1: the stamp of what HID.c sends */
int moc_hid_watch_volume(void (*changed)(int usage, int down));
static void on_volume(int usage, int down){ size_t l = strlen(volume); snprintf(volume + l, sizeof volume - l, "%X%c", usage, down ? '+' : '-'); }
int moc_hid_may_listen(void); int moc_hid_watch_volume(void (*changed)(int, int)); static void heard(int u, int d){ (void)u; (void)d; }
int main(int argc, char **argv){
    if(argc > 1 && !strcmp(argv[1], "refused")){                             /* iOS gives a client and throws the events away: nobody may hear "done" */
        signed_right = 0; moc_hid_touch(0, 1, 10, 10);
        CHECK(!moc_hid_available() && moc_hid_key2("HOMEBUTTON", 1) == 1 && moc_hid_send_text("a") == 1 && moc_hid_key_known("HOMEBUTTON") == -1 && !moc_hid_may_listen() && moc_hid_watch_volume(heard) == 1 && !rec[0], "a build without the right");
        puts(fails ? "HIDLOGIC FAIL" : "HIDLOGIC OK"); return fails != 0;
    }
    moc_hid_prepare(); moc_hid_prepare(); usleep(20000);                       /* a thread makes the client; whoever asks meanwhile waits for it instead of hearing "not available" */
    CHECK(moc_hid_available() == 1 && clients == 1, "available");
    CHECK(moc_hid_key_known("HOMEBUTTON") == 1 && moc_hid_key_known("homebutton") == 1, "HOMEBUTTON");
    CHECK(moc_hid_key_known("VOLUMEUP") == 1 && moc_hid_key_known("VOLUMEDOWN") == 1, "VOLUME");
    CHECK(moc_hid_key_known("#12:64") == 1, "numeric");
    CHECK(moc_hid_key_known("#12:") == 0 && moc_hid_key_known("#70000:1") == 0 && moc_hid_key_known("#1:2x") == 0, "numeric bad");
    CHECK(moc_hid_key_known("KHONGCO") == 0, "unknown");
    /* Menu "Chèn phím (key.press)" của Studio (iOS/Studio.swift keyNames): mọi tên chèn ra phải là phím HID hợp lệ. */
    {
        static const char *const studio_keys[] = {"HOMEBUTTON", "LOCK", "VOLUMEUP", "VOLUMEDOWN", "MUTE", "RETURN", "ESCAPE", "BACKSPACE", "TAB", "SPACE", "UPARROW", "DOWNARROW", "LEFTARROW", "RIGHTARROW",
            "HOME", "END", "PAGEUP", "PAGEDOWN", "DELETE", "PLAYPAUSE", "FORWARD", "REWIND", "BRIGHTUP", "BRIGHTDOWN", "SPOTLIGHT", "SHOW_HIDE_KEYBOARD", NULL};
        for(int i = 0; studio_keys[i]; i++) CHECK(moc_hid_key_known(studio_keys[i]) == 1, studio_keys[i]);
        /* Mọi tên trong bảng của handbook (key: danh sách mã phím) -> đúng trang và mã HID (HID Usage Tables). */
        static const struct { const char *n; unsigned p, u; } doc[] = {{"F1",7,0x3A},{"F9",7,0x42},{"F10",7,0x43},{"F12",7,0x45},{"HYPHEN",7,0x2D},{"EQUAL",7,0x2E},{"BRACKETOPEN",7,0x2F},{"BRACKETCLOSE",7,0x30},{"BACKSLASH",7,0x31},
            {"SEMICOLON",7,0x33},{"QUOTATION",7,0x34},{"ACCENT",7,0x35},{"COMMA",7,0x36},{"DOT",7,0x37},{"SLASH",7,0x38},{"CAPSLOCK",7,0x39},{"PAUSE",7,0x48},{"INSERT",7,0x49},{"HOME",7,0x4A},{"PAGEUP",7,0x4B},{"DELETE",7,0x4C},{"END",7,0x4D},
            {"PAGEDOWN",7,0x4E},{"RIGHTARROW",7,0x4F},{"LEFTARROW",7,0x50},{"DOWNARROW",7,0x51},{"UPARROW",7,0x52},{"LEFTCONTROL",7,0xE0},{"LEFTSHIFT",7,0xE1},{"LEFTALT",7,0xE2},{"LEFTCOMMAND",7,0xE3},{"RIGHTCONTROL",7,0xE4},{"RIGHTSHIFT",7,0xE5},
            {"RIGHTALT",7,0xE6},{"RIGHTCOMMAND",7,0xE7},{"LOCK",12,0x30},{"HOMEBUTTON",12,0x40},{"FORWARD",12,0xB5},{"REWIND",12,0xB6},{"FORWARD2",12,0xB3},{"REWIND2",12,0xB4},{"EJECT",12,0xB8},{"PLAYPAUSE",12,0xCD},{"MUTE",12,0xE2},{"VOLUMEUP",12,0xE9},
            {"VOLUMEDOWN",12,0xEA},{"SPOTLIGHT",12,0x221},{"BRIGHTUP",12,0x6F},{"BRIGHTDOWN",12,0x70},{"SHOW_HIDE_KEYBOARD",12,0x1AE},{"[",7,0x2F},{" ",7,0x2C},{"-",7,0x2D},{"V",7,0x19},{"0",7,0x27}};
        for(size_t i = 0; i < sizeof doc/sizeof *doc; i++){ unsigned p = 0, u = 0; CHECK(moc_hid_key_resolve(doc[i].n, &p, &u) && p == doc[i].p && u == doc[i].u, doc[i].n); }
        CHECK(!moc_hid_key_known("F0") && !moc_hid_key_known("F13") && !moc_hid_key_known("F1x") && !moc_hid_key_known("{"), "phím không có");
    }

    rec[0]=0; moc_hid_key("HOMEBUTTON", 1); moc_hid_key("HOMEBUTTON", 0);
    CHECK(strstr(rec,"> K C:40 1") && strstr(rec,"> K C:40 0"), "HOMEBUTTON = 0C:40");
    rec[0]=0; moc_hid_key("#12:48", 1);
    CHECK(strstr(rec,"> K C:30 1") != NULL, "#12:48 = POWER 0C:30");
    rec[0]=0; moc_hid_key("A", 1);
    CHECK(strstr(rec,"> K 7:4 1") != NULL, "A = 07:04");

    rec[0]=0; CHECK(moc_hid_send_text("Ab1!\n") == 0, "send_text ok");
    const char *want =
        "> K 7:E1 1\n> K 7:4 1\n> K 7:4 0\n> K 7:E1 0\n"     /* 'A' = Shift + a */
        "> K 7:5 1\n> K 7:5 0\n"                              /* 'b' */
        "> K 7:1E 1\n> K 7:1E 0\n"                            /* '1' */
        "> K 7:E1 1\n> K 7:1E 1\n> K 7:1E 0\n> K 7:E1 0\n"  /* '!' = Shift + 1 */
        "> K 7:28 1\n> K 7:28 0\n";                           /* '\n' = Return */
    CHECK(strcmp(rec, want) == 0, "send_text chuỗi sự kiện");
    if(strcmp(rec, want)) fprintf(stderr, "got:\n%s", rec);

    rec[0]=0; CHECK(moc_hid_send_text("ok\xC3\xA9") == 2 && rec[0] == 0, "ngoài ASCII -> 2, không gõ dở");
    CHECK(moc_hid_send_text(NULL) == 1, "NULL -> 1");
    /* giữ Shift qua key.down -> send_text từ chối (3), không đổi trạng thái; nhả rồi gõ lại được */
    rec[0]=0; moc_hid_key("#7:225", 1);
    CHECK(moc_hid_send_text("a") == 3 && strcmp(rec, "> K 7:E1 1\n") == 0, "giữ Shift -> 3, không gõ");
    moc_hid_key("#7:225", 0);
    rec[0]=0; CHECK(moc_hid_send_text("a") == 0 && strcmp(rec, "> K 7:4 1\n> K 7:4 0\n") == 0, "nhả Shift -> gõ bình thường");
    /* tạo sự kiện Shift-down thất bại -> KHÔNG đánh dấu đang giữ (send_text vẫn chạy) */
    g_kb_fail = 1; moc_hid_key("#7:225", 1); g_kb_fail = 0;
    rec[0]=0; CHECK(moc_hid_send_text("b") == 0 && strcmp(rec, "> K 7:5 1\n> K 7:5 0\n") == 0, "Shift-down lỗi không bị coi là đang giữ");
    /* moc_hid_key2 báo trạng thái gửi (engine dùng để KHÔNG ghi nhận phím khi gửi lỗi) */
    g_kb_fail = 1; CHECK(moc_hid_key2("#7:4", 1) == 1, "tạo sự kiện lỗi -> 1"); g_kb_fail = 0;
    CHECK(moc_hid_key2("BADNAME", 1) == 1, "tên lạ -> 1");
    rec[0]=0; CHECK(moc_hid_key2("#7:4", 1) == 0 && moc_hid_key2("#7:4", 0) == 0 && strcmp(rec, "> K 7:4 1\n> K 7:4 0\n") == 0, "gửi được -> 0");
    /* send_text: gửi lỗi giữa chừng -> 4, đã cố nhả các phím vừa nhấn (kể cả Shift) */
    rec[0]=0; g_kb_fail_at = 2;   /* 'A': Shift down OK, chữ down LỖI -> nhả Shift */
    CHECK(moc_hid_send_text("A") == 4 && strcmp(rec, "> K 7:E1 1\n> K 7:E1 0\n") == 0, "send_text chữ lỗi -> nhả Shift, 4");
    rec[0]=0; g_kb_fail_at = 3;   /* 'A': chữ up lỗi lần 1 -> thử lại thành công -> nhả Shift; gõ xong = 0 */
    CHECK(moc_hid_send_text("A") == 0 && strcmp(rec, "> K 7:E1 1\n> K 7:4 1\n> K 7:4 0\n> K 7:E1 0\n") == 0, "send_text up lỗi -> thử lại nhả");
    g_kb_fail_at = 0;
    /* dán Cmd+V: chuỗi sự kiện đúng; dry-run không gửi; giữ phím bổ trợ -> 3; lỗi -> 4 và luôn nhả Cmd */
    rec[0]=0; CHECK(moc_hid_paste(1) == 0 && rec[0] == 0, "paste dry-run không gửi");
    rec[0]=0; CHECK(moc_hid_paste(0) == 0 && strcmp(rec, "> K 7:E3 1\n> K 7:19 1\n> K 7:19 0\n> K 7:E3 0\n") == 0, "paste Cmd+V");
    moc_hid_key("#7:225", 1);
    rec[0]=0; CHECK(moc_hid_paste(0) == 3 && moc_hid_paste(1) == 3 && rec[0] == 0, "giữ Shift -> paste 3, không gửi");
    moc_hid_key("#7:225", 0);
    rec[0]=0; g_kb_fail_at = 2;   /* V down lỗi -> nhả Cmd */
    CHECK(moc_hid_paste(0) == 4 && strcmp(rec, "> K 7:E3 1\n> K 7:E3 0\n") == 0, "paste V lỗi -> nhả Cmd, 4");
    /* R6-05: V-up lỗi 2 lần liên tiếp -> 5 (V kẹt, ghi lại); Cmd vẫn nhả; lần gõ sau nhả V trước; release_stuck */
    rec[0]=0; g_kb_fail_at = 3; g_kb_fail_more = 1;
    CHECK(moc_hid_paste(0) == 5 && strcmp(rec, "> K 7:E3 1\n> K 7:19 1\n> K 7:E3 0\n") == 0, "V kẹt -> 5, Cmd đã nhả");
    g_kb_fail_at = 0; g_kb_fail_more = 0;
    rec[0]=0; CHECK(moc_hid_send_text("b") == 0 && strcmp(rec, "> K 7:19 0\n> K 7:5 1\n> K 7:5 0\n") == 0, "gõ sau: nhả V kẹt trước");
    CHECK(moc_hid_release_stuck() == 0, "hết phím kẹt");
    rec[0]=0; g_kb_fail_at = 2; g_kb_fail_more = 1;   /* 'a': down OK, up lỗi 2 lần -> kẹt */
    CHECK(moc_hid_send_text("a") == 5, "send_text chữ kẹt -> 5");
    g_kb_fail_at = 0; g_kb_fail_more = 0;
    g_kb_fail = 1; CHECK(moc_hid_release_stuck() == 1 && moc_hid_paste(0) == 5, "vẫn kẹt -> không dán"); g_kb_fail = 0;
    rec[0]=0; CHECK(moc_hid_release_stuck() == 0 && strcmp(rec, "> K 7:4 0\n") == 0, "nhả lại được");
    { unsigned u = 0; int sh = 0; CHECK(moc_hid_ascii_usage('A', &u, &sh) == 1 && u == 4 && sh == 1 && moc_hid_ascii_usage('\n', &u, &sh) == 1 && u == 0x28, "ascii_usage"); }
    rec[0]=0; g_kb_fail_at = 1;   /* Cmd down lỗi -> không gửi gì */
    CHECK(moc_hid_paste(0) == 4 && rec[0] == 0, "paste Cmd lỗi -> 4, không gửi");
    g_kb_fail_at = 0;
    /* danh tính phím chuẩn: "a"/"A"/"#0007:4" cùng (7,4); tên lạ -> 0 */
    { unsigned pg = 0, us = 0;
      CHECK(moc_hid_key_resolve("a", &pg, &us) == 1 && pg == 7 && us == 4, "a -> 7:4");
      CHECK(moc_hid_key_resolve("#0007:0004", &pg, &us) == 1 && pg == 7 && us == 4, "#0007:0004 -> 7:4");
      CHECK(moc_hid_key_resolve("HOMEBUTTON", &pg, &us) == 1 && pg == 12 && us == 64, "HOMEBUTTON -> 12:64");
      CHECK(moc_hid_key_resolve("BADNAME", &pg, &us) == 0 && moc_hid_key_resolve(NULL, &pg, &us) == 0, "tên lạ -> 0"); }

    rec[0]=0; moc_hid_touch(0, 3, 375, 667);
    CHECK(strstr(rec,"+F3 m3 0.500,0.500 t1") && strstr(rec,"> D m3 0.500,0.500 t1"), "touch down chuẩn hoá");
    CHECK(sent_by == 0x1000004A2ULL && integrated == 2, "a touch names the built-in touch screen as its sender");
    rec[0]=0; moc_hid_touch(1, 3, 750, 0);
    CHECK(strstr(rec,"+F3 m4 1.000,0.000 t1") != NULL, "touch move mask Position");
    rec[0]=0; moc_hid_touch(2, 3, 750, 0);
    CHECK(strstr(rec,"+F3 m3 1.000,0.000 t0") != NULL, "touch up nhả");

    /* several fingers: each event names every finger that is down; a hand sends its changes together; the end of a script lifts what is left */
    rec[0]=0; moc_hid_touch(0, 1, 75, 667); moc_hid_touch(0, 2, 375, 667);
    CHECK(!strcmp(rec, "+F1 m3 0.100,0.500 t1\n> D m3 0.100,0.500 t1\n+F1 m4 0.100,0.500 t1\n+F2 m3 0.500,0.500 t1\n> D m3 0.500,0.500 t1\n"), "second finger, first repeated, in the order of their numbers");
    rec[0]=0; moc_hid_hand(1); moc_hid_touch(1, 1, 150, 667); moc_hid_touch(1, 2, 300, 667); CHECK(!rec[0], "a hand waits"); moc_hid_hand(0);
    CHECK(!strcmp(rec, "+F1 m4 0.200,0.500 t1\n+F2 m4 0.400,0.500 t1\n> D m4 0.200,0.500 t1\n"), "a hand is one event");
    rec[0]=0; moc_hid_hand(1); moc_hid_touch(1, 1, 75, 667); moc_hid_touch(1, 1, 150, 667); moc_hid_touch(2, 1, 75, 667); moc_hid_hand(0);
    CHECK(!strcmp(rec, "+F1 m3 0.100,0.500 t0\n+F2 m4 0.400,0.500 t1\n> D m3 0.100,0.500 t1\n"), "of several changes of one finger the last one counts");
    rec[0]=0; moc_hid_hand(1); moc_hid_touch(0, 4, 75, 667); moc_hid_touch(1, 4, 150, 667); moc_hid_hand(0); moc_hid_hand(1); moc_hid_touch(0, 5, 75, 667); moc_hid_touch(1, 5, 80, 667); moc_hid_touch(2, 5, 80, 667); moc_hid_hand(0); moc_hid_touch(2, 4, 150, 667);
    CHECK(!strcmp(rec, "+F2 m4 0.400,0.500 t1\n+F4 m3 0.200,0.500 t1\n> D m3 0.200,0.500 t1\n+F2 m4 0.400,0.500 t1\n+F4 m3 0.200,0.500 t0\n> D m3 0.200,0.500 t1\n"), "down and moved in one hand lands there; down and up in one hand is nothing"); if(strncmp(rec, "+F2 m4", 6)) fprintf(stderr, "%s", rec);
    /* pressure and angle: given ones are kept, others differ from event to event; mode 1 keeps the angle at 0 */
    { int differ = 0; double last = -1; for(int i = 0; i < 40; i++){ moc_hid_touch(1, 2, 300, 667); CHECK(pressure_sent >= 1 && pressure_sent <= 17 && twist_sent >= 0 && twist_sent < 360, "natural pressure and angle"); differ += twist_sent != last; last = twist_sent; } CHECK(differ > 30, "the angle changes"); }
    moc_hid_touch_full(1, 2, 300, 667, 250, 45); CHECK(pressure_sent == 250 && twist_sent == 45, "given pressure and angle"); moc_hid_touch_mode(1); moc_hid_touch(1, 2, 300, 667); CHECK(twist_sent == 0 && pressure_sent >= 1, "mode 1"); moc_hid_touch_mode(0);
    rec[0]=0; moc_hid_release_touches(); CHECK(!strcmp(rec, "+F2 m3 0.400,0.500 t0\n> D m3 0.400,0.500 t0\n"), "left fingers are lifted"); rec[0]=0; moc_hid_release_touches(); moc_hid_touch(2, 2, 300, 667); CHECK(!rec[0], "nothing left, a second lift is not sent");
    CHECK(moc_hid_is_ours(1) && !moc_hid_is_ours(2), "own events are known by their time stamp");
    rec[0]=0; CHECK(moc_hid_unicode("a\xE4\xBD\xA0\xF0\x9F\x99\x82") == 0 && !strcmp(rec, "> U1 61 00 60 4F 3D D8 42 DE\n"), "text as UTF-16"); if(strcmp(rec, "> U1 61 00 60 4F 3D D8 42 DE\n")) fprintf(stderr, "%s", rec);
    CHECK(moc_hid_unicode("\xFF") == 2 && moc_hid_unicode("\xE4z") == 2, "not UTF-8");

    main_thread = pthread_self(); CHECK(moc_hid_watch_volume(on_volume) == 0, "volume watcher starts"); for(int i = 0; i < 2000 && !looping; i++) usleep(1000);
    CHECK(looping && scheduled == 1 && seen_cb, "volume watcher runs once, not on the main run loop");
    if(seen_cb){
        int ev[][4] = {{3,0x0C,0xE9,1},{3,0x0C,0xE9,0},{3,0x0C,0xEA,1},{3,0x07,0xE9,1},{3,0x0C,0x40,1},{11,0x0C,0xE9,1}};
        for(size_t i = 0; i < sizeof ev / sizeof *ev; i++) seen_cb(0,0,0,ev[i]);
        CHECK(!strcmp(volume,"E9+E9-EA+"), "only the two volume buttons are reported");
        moc_hid_key("VOLUMEUP", 1); event_stamp = 1; seen_cb(0,0,0,ev[0]); event_stamp = 77; CHECK(!strcmp(volume,"E9+E9-EA+"), "the button a script presses is not the user's");
        void (*late)(void*,void*,void*,void*) = seen_cb; int freed = released, made = clients;
        CHECK(moc_hid_watch_volume(0) == 0, "stop"); late(0,0,0,ev[0]); CHECK(!strcmp(volume,"E9+E9-EA+"), "silent after stop");
        for(int i = 0; i < 2000 && released < freed + 2; i++) usleep(1000);
        CHECK(!looping && !seen_cb && scheduled == 0 && released == freed + 2, "stop ends the thread and gives the client back: the device wakes nobody any more");
        for(int k = 0; k < 20; k++){ CHECK(moc_hid_watch_volume(on_volume) == 0 && moc_hid_watch_volume(on_volume) == 0, "start again"); if(k % 2) usleep(3000); CHECK(moc_hid_watch_volume(0) == 0, "stop again"); for(int i = 0; i < 2000 && released < freed + 2*(k+2); i++) usleep(1000); }
        CHECK(clients == made + 20 && released == freed + 42 && scheduled == 0, "started and stopped twenty times, also before the loop ran");
    }
    if(fails){ fprintf(stderr,"HIDLOGIC FAIL (%d)\n", fails); return 1; }
    puts("HIDLOGIC OK");
    return 0;
}
