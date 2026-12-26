#define _GNU_SOURCE
#include "host.h"
#include <malloc.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <unistd.h>
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static char *calls; static size_t used;
void mock_call(const char *line){ pthread_mutex_lock(&lock); size_t n = strlen(line); calls = realloc(calls, used + n + 2); memcpy(calls + used, line, n); used += n; calls[used++] = '\n'; calls[used] = 0; pthread_mutex_unlock(&lock); }
char *mock_calls(void){ pthread_mutex_lock(&lock); char *r = calls ? calls : strdup(""); calls = NULL; used = 0; pthread_mutex_unlock(&lock); return r; }
char *mock_facts(void){ malloc_trim(0); struct mallinfo2 m = mallinfo2(); struct rusage u; getrusage(RUSAGE_SELF, &u); char *r; return asprintf(&r, "%zu %zu %ld %lld", m.uordblks + m.hblkhd, m.arena + m.hblkhd, u.ru_nvcsw, (long long)(u.ru_utime.tv_sec + u.ru_stime.tv_sec)*1000000 + u.ru_utime.tv_usec + u.ru_stime.tv_usec) < 0 ? NULL : r; }
#define CALL(...) do{ char b_[512]; snprintf(b_, sizeof b_, __VA_ARGS__); mock_call(b_); }while(0)
static int locked = 1;
void mock_capture(void){ static int us; if(!us){ const char *s = getenv("MOCK_CAPTURE_US"); us = s ? atoi(s) : 60000; } mock_call("capture"); usleep((useconds_t)us); }
static int shown = 1;
void mock_screen(int shows){ __atomic_store_n(&shown, shows, __ATOMIC_SEQ_CST); }
int moc_sys_screen_small(int w, int h, int ow, int oh, unsigned char *out, uint64_t *mark){
    if(w != 8 || h != 16 || ow < 1 || oh < 1 || ow > w || oh > h) return 1;
    mock_capture(); int now = __atomic_load_n(&shown, __ATOMIC_SEQ_CST);
    if(*mark == (uint64_t)now) return MOC_SCREEN_SAME;
    memset(out, now, (size_t)ow * (size_t)oh * 4); *mark = (uint64_t)now; return 0;
}
int moc_hid_available(void){ return 1; }
void moc_hid_touch(int phase, int finger, double x, double y){ CALL("touch %d %d %g %g", phase, finger, x, y); }
int moc_hid_key_known(const char *name){ return !strcmp(name, "HOMEBUTTON") || !strcmp(name, "LOCK"); }
int moc_hid_key2(const char *name, int down){ CALL("key %s %d", name, down); if(down) locked = !strcmp(name, "LOCK"); return 0; }
int moc_hid_show_pose(int on){ CALL("pose %d", on); return 0; }
static int mouse_refused, mouse_open, board_open;
void mock_mouse_refuse(int on){ mouse_refused = on; }
void *moc_input_device_open(const MocInputProperty *p, int count, const unsigned char *descriptor, size_t length, char *err, size_t cap){
    if(mouse_refused){ snprintf(err, cap, "iOS refused the virtual device (entitlement com.apple.hid.manager.user-access-device)"); return NULL; }
    const char *product = ""; for(int i = 0; i < count; i++) if(!strcmp(p[i].key, "Product")) product = p[i].text;
    CALL("device open %s %d %zu %02x", product, count, length, descriptor[0]); if(strstr(product, "Keyboard")){ board_open = 1; return &board_open; } mouse_open = 1; return &mouse_open;
}
int moc_input_device_report(void *device, const unsigned char *r, size_t n){
    if(device == &board_open && board_open && n == 8){ CALL("keys %02x %02x %d %d %d %d %d %d", r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7]); return 0; }
    if(device != &mouse_open || !mouse_open || n != 10) return -1;
    CALL("mouse %u %d %d %d %d", (unsigned)(r[0] | r[1] << 8 | r[2] << 16 | (unsigned)r[3] << 24), (int16_t)(r[4] | r[5] << 8), (int16_t)(r[6] | r[7] << 8), (int8_t)r[8], (int8_t)r[9]); return 0;
}
void moc_input_device_close(void *device){ if(device == &mouse_open){ CALL("device close"); mouse_open = 0; } if(device == &board_open){ CALL("keyboard close"); board_open = 0; } }
int moc_sys_open_app(const char *b){ CALL("open %s", b); return *b ? 0 : 2; }
int moc_sys_pid(const char *b, const char *p){ (void)p; return !strcmp(b, "com.demo") ? 77 : 0; }
int moc_sys_kill(int pid, int sig){ CALL("kill %d %d", pid, sig); return 0; }
int moc_sys_respring(void){ CALL("respring"); return 0; }
int moc_sys_reboot(void){ CALL("reboot"); return 0; }
int moc_sys_halt(void){ CALL("halt"); return 0; }
int moc_sys_locked(void){ return locked; }
int moc_cs_front_orien(void){ return 1; }
int moc_sys_passcode(void){ return 0; }
int moc_sys_wake(void){ CALL("wake"); return 0; }
char *moc_sys_answer(const char *q){ char *r; return asprintf(&r, "%s-value", q) < 0 ? NULL : r; }
int moc_sys_set_name(const char *n){ CALL("name %s", n); return 0; }
unsigned char *moc_sys_icon(const char *b, size_t *n){ if(strcmp(b, "com.demo")) return NULL; unsigned char *p = malloc(4); memcpy(p, "\x89PNG", 4); *n = 4; return p; }
char *moc_sys_front(void){ return strdup("com.demo"); }
struct item { char *key, *value; struct item *next; };
static struct item *dict, *queue;
static char *copy(const char *s, size_t *n){ if(!s) return NULL; *n = strlen(s); return strdup(s); }
static struct item *find(struct item *i, const char *k){ for(; i; i = i->next) if(!strcmp(i->key, k)) return i; return NULL; }
int moc_proc_exchange(const char *k, const char *v, char **old, size_t *n){ pthread_mutex_lock(&lock); struct item *i = find(dict, k); if(!i){ i = calloc(1, sizeof *i); i->key = strdup(k); i->next = dict; dict = i; } *old = i->value; if(i->value) *n = strlen(i->value); i->value = strdup(v); pthread_mutex_unlock(&lock); return 0; }
int moc_proc_set(const char *k, const char *v){ char *old = NULL; size_t n; moc_proc_exchange(k, v, &old, &n); free(old); return 0; }
char *moc_proc_get_copy(const char *k, size_t *n){ pthread_mutex_lock(&lock); struct item *i = find(dict, k); char *r = copy(i ? i->value : NULL, n); pthread_mutex_unlock(&lock); return r; }
size_t moc_proc_queue_push(const char *k, const char *v){ pthread_mutex_lock(&lock); struct item *i = calloc(1, sizeof *i), **p = &queue; i->key = strdup(k); i->value = strdup(v); size_t n = 1; for(; *p; p = &(*p)->next) n += !strcmp((*p)->key, k); *p = i; pthread_mutex_unlock(&lock); return n; }
char *moc_proc_queue_pop(const char *k, size_t *n){ pthread_mutex_lock(&lock); char *r = NULL; for(struct item **p = &queue; *p; p = &(*p)->next) if(!strcmp((*p)->key, k)){ struct item *i = *p; *p = i->next; r = i->value; *n = strlen(r); free(i->key); free(i); break; } pthread_mutex_unlock(&lock); return r; }
char *moc_proc_api(const char *kind, const char *op, const char *body, size_t n, int *status){ (void)body; (void)n; *status = 200; char *r; return asprintf(&r, "{\"%s\":\"%s\"}", kind, op) < 0 ? NULL : r; }
int moc_host_zip_open2(const char *p, int f, const char *pw, int aes, void **out){ (void)p; (void)f; (void)pw; (void)aes; *out = NULL; return 1; }
int moc_host_zip_open_fd(int fd, int w, const char *pw, int aes, void **out){ (void)w; (void)pw; (void)aes; close(fd); *out = NULL; return 1; }
int moc_host_zip_count(void *h, int *n){ (void)h; *n = 0; return 1; }
int moc_host_zip_entry_name(void *h, int i, char *o, size_t c){ (void)h; (void)i; (void)o; (void)c; return 1; }
int moc_host_zip_entry_size(void *h, int i, long *n){ (void)h; (void)i; *n = 0; return 1; }
int moc_host_zip_read(void *h, int i, unsigned char **o, size_t *n){ (void)h; (void)i; *o = NULL; *n = 0; return 1; }
int moc_host_zip_close(void *h, int d){ (void)h; (void)d; return 0; }
int moc_host_zip_item(void *h, int i, MocZipItem *o){ (void)h; (void)i; (void)o; return 1; }
int moc_host_zip_item_open(void *h){ (void)h; return 1; }
int moc_host_zip_item_read(void *h, void *b, int n){ (void)h; (void)b; (void)n; return -1; }
int moc_host_zip_item_close(void *h){ (void)h; return 1; }
char *moc_cs_home_apps(const char *language){
    char *r; return asprintf(&r, "com.demo\tDemo %s\t1\tUser\t/b\t/d\t\ncom.apple.x\t\t2\tSystem\t/s\t/var/mobile\t\n", language) < 0 ? NULL : r;
}
