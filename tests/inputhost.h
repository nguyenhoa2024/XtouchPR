/* Input host of tests/handbook.c: names from the real tables, and every touch and key given back to the watcher of Lua/compat/input.c, so that a script can read what was sent with hid_stop_record(). */
#include <stdint.h>
#include "CompatInput.h"
#include "KeyNames.h"
static void (*input_seen)(const MocInputEvent *);
static char input_reports[8192]; static int input_devices, input_refuse, input_hand;                    /* virtual devices: every report as hex; how many are open */
int moc_input_watch(int place, void (*seen)(const MocInputEvent *)){ (void)place; input_seen = seen; return 0; }
void moc_hid_touch(int phase, int finger, double x, double y){ MocInputEvent e = {.touch = 1, .phase = phase, .finger = finger, .x = x, .y = y, .simulated = 1}; if(input_seen) input_seen(&e); }
void moc_hid_touch_force(int phase, int finger, double x, double y, double pressure){ MocInputEvent e = {.touch = 1, .phase = phase, .finger = finger, .x = x, .y = y, .pressure = pressure, .simulated = 1}; if(input_seen) input_seen(&e); }
int moc_hid_available(void){ return 1; }
int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage){ uint32_t p = 0, u = 0; if(!name || !key_usage(name, &p, &u)) return 0; *page = p; *usage = u; return 1; }
int moc_hid_key_known(const char *name){ unsigned p, u; return moc_hid_key_resolve(name, &p, &u); }
int moc_hid_ascii_usage(unsigned char c, unsigned *usage, int *shift){ uint32_t u = 0; int s = 0; if(!ascii_usage(c, &u, &s)) return 0; *usage = u; *shift = s; return 1; }
int moc_hid_key2(const char *name, int down){ MocInputEvent e = {.phase = down ? 0 : 2, .simulated = 1}; if(!moc_hid_key_resolve(name, &e.page, &e.usage)) return 1; if(input_seen) input_seen(&e); return 0; }
void moc_hid_key(const char *name, int down){ (void)moc_hid_key2(name, down); }
void moc_hid_hand(int open){ input_hand = open; }
/* A user's finger at (x, y), as text typed by an input method "x,y"; other text is swallowed. */
int moc_hid_unicode(const char *s){ double x, y; if(!strcmp(s,"refused")) return 1; if(sscanf(s, "%lf,%lf", &x, &y) == 2){ MocInputEvent e = {.touch = 1, .x = x, .y = y, .finger = 1}; if(input_seen) input_seen(&e); } return 0; }
void *moc_input_device_open(const MocInputProperty *p, int n, const unsigned char *descriptor, size_t length, char *err, size_t cap){
    (void)descriptor; if(input_refuse || length < 40){ snprintf(err, cap, "refused"); return NULL; }
    for(int i = 0; i < n; i++) if(!strcmp(p[i].key,"Product") && p[i].text && !strcmp(p[i].text,"refused")){ snprintf(err, cap, "refused"); return NULL; }
    input_devices++; *input_reports = 0; return &input_devices;
}
int moc_input_device_report(void *d, const unsigned char *r, size_t n){ (void)d; size_t l = strlen(input_reports); for(size_t i = 0; i < n && l + 4 < sizeof input_reports; i++) l += (size_t)sprintf(input_reports + l, "%02x", r[i]); if(l + 2 < sizeof input_reports) strcat(input_reports, " "); return 0; }
void moc_input_device_close(void *d){ (void)d; input_devices--; }
